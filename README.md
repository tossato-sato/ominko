# Game Backlog

App Android em Flutter para catalogar meu backlog de jogos.

## Funcionalidades (esqueleto)
- Cadastrar, editar e remover jogos (deslize para a esquerda para apagar)
- Status: Na fila, Jogando, Zerado, Abandonado, com filtro por status
- Plataforma, nota (1 a 5 estrelas) e anotações
- Dados salvos localmente no aparelho

## Estrutura
```
lib/
  main.dart                 # entrada do app, tema e provider
  models/game.dart          # modelo Game + enum GameStatus
  data/game_repository.dart # persistência (SharedPreferences)
  state/game_store.dart     # estado (ChangeNotifier)
  screens/                  # telas de lista e formulário
```

## Rodando
```
flutter pub get
flutter emulators --launch Pixel_API_36
flutter run
```
