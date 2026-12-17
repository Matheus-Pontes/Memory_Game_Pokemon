import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:memory_game_pokemon/config/config.dart';
import 'package:memory_game_pokemon/models/game_card.dart';
import 'package:memory_game_pokemon/models/user.dart';
import 'package:memory_game_pokemon/models/user_record.dart';
import 'package:memory_game_pokemon/models/user_view_model.dart';
import 'package:memory_game_pokemon/pages/components/GameCards/card_back.dart';
import 'package:memory_game_pokemon/pages/components/GameCards/card_front.dart';
import 'package:memory_game_pokemon/pages/components/GameCards/glass_container.dart';
import 'package:memory_game_pokemon/pages/components/base_layout.page.dart';
import 'package:memory_game_pokemon/pages/components/game_lose_modal.page.dart';
import 'package:memory_game_pokemon/pages/components/game_winner_modal.page.dart';
import 'package:memory_game_pokemon/pages/login.page.dart';
import 'package:memory_game_pokemon/services/game_service.dart';
import 'package:memory_game_pokemon/services/songs_service.dart';
import 'package:memory_game_pokemon/services/user_service.dart';

class GamePage extends StatefulWidget {
  final UserViewModel user;

  const GamePage({super.key, required this.user});

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> {
  static const _totalSeconds = 60;
  static const _urgentSeconds = 10;
  static const _previewDuration = Duration(seconds: 3);
  static const _mismatchDelay = Duration(milliseconds: 800);
  static const _primaryColor = Color(0xFFFF4B4B);

  final Config _configuracoes = Config();
  final GameService _gameService = GameService();
  final UserService _userService = UserService();

  List<GameCard> cards = [];
  GameCard? firstCard;
  bool lockBoard = false;
  int colunas = 1;
  String labelNivel = '';

  Timer? _timer;
  int _timerGameSeconds = _totalSeconds;
  bool _isPreviewing = true;
  bool _gameFinished = false;

  int get _totalPares => cards.length ~/ 2;
  int get _paresEncontrados => cards.where((c) => c.isMatched).length ~/ 2;

  @override
  void initState() {
    super.initState();
    _initGame();
  }

  @override
  void dispose() {
    _timer?.cancel(); // cancela antes do super.dispose()
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Lógica do jogo
  // ---------------------------------------------------------------------------

  void _initGame() {
    final nivel = _configuracoes.niveisConfiguracao[widget.user.level];
    final int pares = nivel?['Pares'] ?? 0;
    colunas = max(1, nivel?['Colunas'] ?? 1);

    SongsService().playAudioGameBoard();
    labelNivel = _gameService.nivelGame(widget.user.level);

    _loadCards(pares);
  }

  Future<void> _loadCards(int pares) async {
    // Mostra as cartas viradas para o jogador memorizar
    setState(() {
      cards = _gameService.getPokemonData(pares);
      _isPreviewing = true;
      lockBoard = true;
    });

    await Future.delayed(_previewDuration);
    if (!mounted) return;

    setState(() {
      cards = _gameService.flippedCards(cards);
      _isPreviewing = false;
      lockBoard = false;
    });

    _iniciarContagem();
  }

  void _iniciarContagem() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      if (_timerGameSeconds > 1) {
        setState(() => _timerGameSeconds--);
      } else {
        timer.cancel();
        setState(() {
          _timerGameSeconds = 0;
          lockBoard = true;
          _gameFinished = true;
        });

        showDialog(
          context: context,
          barrierDismissible: false,
          barrierColor: Colors.black.withValues(alpha: 0.8),
          builder: (_) => GameLoseModal(user: widget.user),
        );
      }
    });
  }

  void _onCardTap(GameCard card) {
    if (lockBoard || card.isFlipped || card.isMatched) return;

    setState(() => card.isFlipped = true);

    if (firstCard == null) {
      firstCard = card;
      return;
    }

    final first = firstCard!;
    lockBoard = true;

    if (first.value == card.value) {
      // MATCH
      setState(() {
        first.isMatched = true;
        card.isMatched = true;
      });
      _resetTurn();
      _verifyWinTheGame();
    } else {
      // NÃO MATCH
      Future.delayed(_mismatchDelay, () {
        if (!mounted) return;
        setState(() {
          first.isFlipped = false;
          card.isFlipped = false;
        });
        // Se o tempo acabou enquanto as cartas desviravam, o tabuleiro continua travado
        _resetTurn(unlock: !_gameFinished);
      });
    }
  }

  Future<void> _verifyWinTheGame() async {
    if (_gameFinished || !cards.every((card) => card.isMatched)) return;

    _gameFinished = true;
    _timer?.cancel();

    // Mesmo valor de antes: segundos gastos para completar o jogo
    final tempoGasto = _totalSeconds - _timerGameSeconds;

    final usuario = User(
      userId: widget.user.userId,
      name: widget.user.name,
      userRecord: UserRecord(
        userId: widget.user.userId,
        timeRecord: tempoGasto,
        levelGame: widget.user.level,
      ),
    );

    final success = await _userService.atualizarUsuario(usuario);
    if (!mounted) return;

    if (success) {
      showDialog(
        context: context,
        barrierDismissible: false,
        barrierColor: Colors.black.withValues(alpha: 0.8),
        builder: (_) => GameWinnerModal(
          user: widget.user,
          tempoRestante: tempoGasto,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não foi possível salvar seu recorde. Tente novamente.'),
        ),
      );
    }
  }

  void _resetTurn({bool unlock = true}) {
    firstCard = null;
    lockBoard = !unlock;
  }

  // ---------------------------------------------------------------------------
  // Saída
  // ---------------------------------------------------------------------------

  Future<void> _onSairPressed() async {
    if (_gameFinished) {
      _irParaLogin();
      return;
    }

    // Pausa o tempo enquanto o jogador decide
    _timer?.cancel();

    final sair = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sair da partida?'),
        content: const Text('Seu progresso nesta partida será perdido.'),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Continuar',
              style: TextStyle(color: Colors.blue),),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Sair',
              style: TextStyle(color: _primaryColor),
            ),
          ),
        ],
      ),
    );

    if (!mounted) return;

    if (sair ?? false) {
      _irParaLogin();
    } else if (!_isPreviewing && !_gameFinished) {
      _iniciarContagem(); // retoma o tempo
    }
  }

  void _irParaLogin() {
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
        pageBuilder: (_, __, ___) => const LoginPage(),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // UI
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false, // botão voltar do Android também pede confirmação
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onSairPressed();
      },
      child: BaseLayout(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  children: [
                    _buildTopBar(),
                    const SizedBox(height: 12),
                    _buildTimeProgress(),
                    const SizedBox(height: 16),
                    _buildLevelInfo(),
                    const SizedBox(height: 16),
                    Expanded(
                      child: Center(
                        // Rola em telas pequenas em vez de estourar
                        child: SingleChildScrollView(
                          child: GlassContainer(child: _buildGrid()),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildBottomBar(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    final urgente = _timerGameSeconds <= _urgentSeconds && !_isPreviewing;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _HudChip(
          icon: Icons.style_rounded,
          label: '$_paresEncontrados/$_totalPares pares',
        ),
        _HudChip(
          icon: Icons.timer_outlined,
          label: '${_timerGameSeconds}s',
          color: urgente ? Colors.redAccent : Colors.white,
          highlight: urgente,
        ),
      ],
    );
  }

  Widget _buildBottomBar() {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: OutlinedButton.icon(
        onPressed: _onSairPressed,
        icon: const Icon(Icons.logout_rounded, size: 20),
        label: const Text('Sair da partida'),
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.white,
          backgroundColor: Colors.black.withValues(alpha: 0.15),
          side: const BorderSide(color: Colors.white54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  Widget _buildTimeProgress() {
    final urgente = _timerGameSeconds <= _urgentSeconds && !_isPreviewing;

    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: _timerGameSeconds / _totalSeconds),
            duration: const Duration(milliseconds: 400),
            builder: (context, value, _) => LinearProgressIndicator(
              value: value,
              minHeight: 8,
              backgroundColor: Colors.white24,
              color: urgente ? Colors.redAccent : Colors.amber,
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 250),
          child: _isPreviewing
              ? const Padding(
                  padding: EdgeInsets.only(top: 10),
                  child: Text(
                    'Memorize as cartas!',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      shadows: [
                        Shadow(
                          offset: Offset(0, 2),
                          blurRadius: 4,
                          color: Colors.black38,
                        ),
                      ],
                    ),
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }

  Widget _buildLevelInfo() {
    if (labelNivel.isEmpty) return const SizedBox.shrink();

    return Semantics(
      label: 'Nível $labelNivel',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.25),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Colors.yellow.withValues(alpha: 0.6),
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48,
              height: 48,
              padding: const EdgeInsets.all(6),
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: Image.asset(
                'assets/images/game_level/$labelNivel.png',
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const Icon(
                  Icons.catching_pokemon,
                  color: _primaryColor,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'NÍVEL',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.5,
                  ),
                ),
                Text(
                  labelNivel,
                  style: const TextStyle(
                    color: Colors.yellow,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 16),
            
          ],
        ),
      ),
    );
  }

  Widget _buildGrid() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: cards.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: colunas,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
      ),
      itemBuilder: (context, index) => _buildCard(cards[index]),
    );
  }

  Widget _buildCard(GameCard card) {
    final visivel = card.isFlipped || card.isMatched;

    return Semantics(
      button: true,
      label: visivel ? 'Carta virada' : 'Carta escondida',
      child: GestureDetector(
        onTap: () => _onCardTap(card),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 400),
          transitionBuilder: (child, animation) {
            final rotate = Tween(begin: pi, end: 0.0).animate(animation);
            return AnimatedBuilder(
              animation: rotate,
              child: child,
              builder: (context, child) => Transform(
                transform: Matrix4.rotationY(rotate.value),
                alignment: Alignment.center,
                child: child,
              ),
            );
          },
          // A key diferente garante que o AnimatedSwitcher perceba a troca
          child: KeyedSubtree(
            key: ValueKey(visivel),
            child: visivel ? cardFront(card) : cardBack(),
          ),
        ),
      ),
    );
  }
}

/// Pílula de informação do topo (tempo, pares, jogadas).
class _HudChip extends StatelessWidget {
  const _HudChip({
    required this.icon,
    required this.label,
    this.color = Colors.white,
    this.highlight = false,
  });

  final IconData icon;
  final String label;
  final Color color;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: highlight
            ? Colors.white
            : Colors.black.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}