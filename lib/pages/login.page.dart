import 'package:material_ui/material_ui.dart';
import 'package:memory_game_pokemon/pages/components/base_layout.page.dart';
import 'package:memory_game_pokemon/services/login_service.dart';
import 'package:memory_game_pokemon/services/songs_service.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  // Cores
  static const _headerColor = Colors.redAccent;
  static const _primaryColor = Color(0xFFFF4B4B);

  // Medidas
  static const _maxWidth = 400.0;
  static const _borderRadius = 20.0;
  static const _padding = 24.0;
  static const _buttonHeight = 56.0;
  static const _maxNameLength = 20;

  final LoginService _loginService = LoginService();
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nomeTreinadorController;

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    SongsService.instance.playAudioLogin();
    _nomeTreinadorController = TextEditingController();
  }

  @override
  void dispose() {
    _nomeTreinadorController.dispose();
    super.dispose();
  }

  Future<void> _iniciarJogo() async {
    if (_isLoading) return; // evita toque duplo

    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      await _loginService.iniciarJogo(
        context,
        _nomeTreinadorController.text.trim(),
        0,
      );
      _nomeTreinadorController.clear();
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String? _validarNome(String? value) {
    final nome = value?.trim() ?? '';
    if (nome.isEmpty) return 'Digite o nome do treinador';
    if (nome.length < 2) return 'O nome precisa ter ao menos 2 letras';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return BaseLayout(
      child: SafeArea(
        child: Center(
          // Evita overflow quando o teclado abre
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _maxWidth),
              child: _EntryAnimation(
                child: Material(
                  elevation: 12,
                  shadowColor: Colors.black54,
                  borderRadius: BorderRadius.circular(_borderRadius),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildHeader(),
                      _buildLoginCard(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: _padding,
        vertical: 28,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFF6B6B), _headerColor],
        ),
      ),
      child: const Column(
        children: [
          Icon(Icons.catching_pokemon, size: 48, color: Colors.white),
          SizedBox(height: 12),
          Text(
            'Pokémon',
            style: TextStyle(
              color: Colors.yellow,
              fontSize: 28,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
              shadows: [
                Shadow(
                  color: Colors.blueAccent,
                  offset: Offset(2, 2),
                  blurRadius: 2,
                ),
              ],
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Memory Game',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 12),
          Text(
            'Prepare-se para testar sua memória',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70),
          ),
        ],
      ),
    );
  }

  Widget _buildLoginCard() {
    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.all(_padding),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _nomeTreinadorController,
              enabled: !_isLoading,
              cursorColor: _headerColor,
              maxLength: _maxNameLength,
              textInputAction: TextInputAction.done,
              textCapitalization: TextCapitalization.words,
              autofillHints: const [AutofillHints.username],
              validator: _validarNome,
              onFieldSubmitted: (_) => _iniciarJogo(), // Enter inicia o jogo
              style: const TextStyle(color: Colors.black87),
              decoration: InputDecoration(
                labelText: 'Seu nome de treinador',
                hintText: 'Ex: Ash Ketchum',
                hintStyle: const TextStyle(fontSize: 13, color: Colors.black38),
                floatingLabelStyle: const TextStyle(color: _headerColor),
                prefixIcon: const Icon(Icons.person_outline),
                prefixIconColor: WidgetStateColor.resolveWith(
                  (states) => states.contains(WidgetState.focused)
                      ? _headerColor
                      : Colors.black45,
                ),
                counterText: '', // esconde o contador "0/20"
                border: _inputBorder(Colors.black26),
                enabledBorder: _inputBorder(Colors.black26),
                focusedBorder: _inputBorder(_headerColor, width: 2),
                errorBorder: _inputBorder(Colors.red.shade700),
                focusedErrorBorder: _inputBorder(Colors.red.shade700, width: 2),
              ),
            ),
            const SizedBox(height: 20),
            _buildMainButton(),
            const SizedBox(height: 12),
            _buildRankingButton(),
          ],
        ),
      ),
    );
  }

  OutlineInputBorder _inputBorder(Color color, {double width = 1}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  Widget _buildMainButton() {
    return SizedBox(
      height: _buttonHeight,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: _primaryColor,
          foregroundColor: Colors.white,
          disabledBackgroundColor: _primaryColor.withValues(alpha: 0.6),
          disabledForegroundColor: Colors.white70,
          elevation: 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        onPressed: _isLoading ? null : _iniciarJogo,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: _isLoading
              ? const SizedBox(
                  key: ValueKey('loading'),
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    color: Colors.white,
                  ),
                )
              : const Row(
                  key: ValueKey('label'),
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Iniciar jornada',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(width: 8),
                    Icon(Icons.arrow_forward_rounded, size: 20),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildRankingButton() {
    return SizedBox(
      height: 48, // área de toque confortável
      child: TextButton.icon(
        style: TextButton.styleFrom(
          foregroundColor: Colors.black54,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        onPressed: _isLoading
            ? null
            : () => _loginService.carregarRanking(context),
        icon: const Icon(Icons.emoji_events, color: Colors.amber),
        label: const Text(
          'Ver ranking',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

/// Entrada suave: fade + leve deslocamento de baixo para cima.
class _EntryAnimation extends StatelessWidget {
  const _EntryAnimation({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 24 * (1 - value)),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}