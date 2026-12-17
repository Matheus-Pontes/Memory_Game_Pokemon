import 'package:material_ui/material_ui.dart';
import 'package:memory_game_pokemon/models/user.dart';
import 'package:memory_game_pokemon/models/user_record.dart';
import 'package:memory_game_pokemon/models/user_view_model.dart';
import 'package:memory_game_pokemon/pages/game.page.dart';
import 'package:memory_game_pokemon/services/songs_service.dart';
import 'package:memory_game_pokemon/services/user_service.dart';

class LoginService {

  final UserService _usuarioService = UserService();

  Future<void> iniciarJogo(BuildContext context, String nomeTreinador, int? nivel)  async {

    if (nomeTreinador.isEmpty) {
      showDialog(
        context: context, 
        builder: (BuildContext context) {
          return AlertDialog(
            title: const Text('Alerta !!!', style: TextStyle(color: Colors.redAccent)),
            content: const Text('Digite seu nome treinador !!!') ,
            actions: [
              TextButton(
                style: TextButton.styleFrom(textStyle: Theme.of(context).textTheme.labelLarge),
                child: const Text('Ok', style: TextStyle(color: Colors.black),),
                onPressed: () {
                  Navigator.of(context).pop();
                },
              ),
            ],
          );
      });

      

      return ;
    }

    // Criar Usuario
    User usuario = User(
      name: nomeTreinador, 
      userRecord: UserRecord(levelGame: nivel, timeRecord: 0)
    );

    UserViewModel usuarioCriado = await _usuarioService.inserirUsuario(usuario);

    Navigator.push(context, 
      PageRouteBuilder(
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
        pageBuilder: (_, _, _) => GamePage(user: usuarioCriado),)).then((_) {
            SongsService().playAudioLogin();
        });
  }


  Future<void> carregarRanking(BuildContext context) async {
    
    // Vai carregar os dados 
    Map<int, List<UserViewModel>> records = await _usuarioService.obterRanking();
    
    showDialog(
      context: context,
      builder: (dialogContext) {
        return DefaultTabController(
          length: 3,
          child: Dialog(
            backgroundColor: const Color.fromARGB(255, 37, 37, 37),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(
                color: Colors.yellow.withOpacity(0.35),
              ),
            ),
            child: SizedBox(
              width: double.maxFinite,
              height: 430,
              child: Column(
                children: [
                  // Cabeçalho
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 12, 12),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'RANKING',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Sua evolução',
                                style: TextStyle(
                                  color: Colors.white60,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () =>
                              Navigator.pop(dialogContext),
                          icon: const Icon(
                            Icons.close,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Abas de evolução
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF242424),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: TabBar(
                      indicatorSize: TabBarIndicatorSize.tab,
                      dividerColor: Colors.transparent,
                      indicator: BoxDecoration(
                        color: Colors.yellow.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.yellow,
                        ),
                      ),
                      tabs: [
                        Tab(
                          height: 76,
                          icon: Image.asset(
                            'assets/images/game_level/pichu.png',
                            width: 42,
                          ),
                          text: 'Pichu',
                        ),
                        Tab(
                          height: 76,
                          icon: Image.asset(
                            'assets/images/game_level/pikachu.png',
                            width: 42,
                          ),
                          text: 'Pikachu',
                        ),
                        Tab(
                          height: 76,
                          icon: Image.asset(
                            'assets/images/game_level/raichu.png',
                            width: 42,
                          ),
                          text: 'Raichu',
                        ),
                      ],
                      labelColor: Colors.yellow,
                      unselectedLabelColor: Colors.white54,
                      labelStyle: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Ranking
                  Expanded(
                    child: TabBarView(
                      children: [
                        _buildRankingList(records[0] ?? []),
                        _buildRankingList(records[1] ?? []),
                        _buildRankingList(records[2] ?? []),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );


  }

  Widget _buildRankingList(List<UserViewModel> ranking) {
    if (ranking.isEmpty) {
      return const Center(child: Text('Nenhum recorde ainda.'));
    }
    return ListView.builder(
      itemCount: ranking.length,
      itemBuilder: (context, index) {
        final user = ranking[index];
        return ListTile(
          leading: Text('${index + 1}.', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.white),),
          title: Text(user.name, style: const TextStyle(fontSize: 15, color: Colors.white),),
          trailing: Text('${user.timeRecord} s', style: const TextStyle(fontSize: 12, color: Colors.white),),
        );
      },
    );
  }

}