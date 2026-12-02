import 'package:flutter/foundation.dart';

import '../data/profile_repository.dart';
import '../models/user_profile.dart';

/// O que fazer com uma imagem do perfil ao salvar.
class ImageChange {
  const ImageChange.keep()
      : newPath = null,
        remove = false;
  const ImageChange.replace(String this.newPath) : remove = false;
  const ImageChange.remove()
      : newPath = null,
        remove = true;

  /// Arquivo recém-escolhido (temporário).
  final String? newPath;
  final bool remove;
}

/// Estado global do perfil do usuário.
class ProfileStore extends ChangeNotifier {
  ProfileStore(this._repo);

  final ProfileRepository _repo;
  UserProfile _profile = const UserProfile();
  bool _loading = true;

  UserProfile get profile => _profile;
  bool get loading => _loading;

  Future<void> load() async {
    _profile = await _repo.load();
    _loading = false;
    notifyListeners();
  }

  /// Salva as informações de texto/cor e aplica as mudanças de imagem.
  Future<void> save(
    UserProfile updated, {
    ImageChange photo = const ImageChange.keep(),
    ImageChange banner = const ImageChange.keep(),
  }) async {
    final photoPath = await _apply(_profile.photoPath, photo, 'avatar');
    final bannerPath = await _apply(_profile.bannerPath, banner, 'banner');

    _profile = updated.copyWith(
      photoPath: photoPath,
      clearPhoto: photoPath == null,
      bannerPath: bannerPath,
      clearBanner: bannerPath == null,
    );
    notifyListeners();
    await _repo.save(_profile);
  }

  /// Devolve o caminho final da imagem, apagando a antiga se ela mudou.
  Future<String?> _apply(String? old, ImageChange change, String prefix) async {
    String? result = old;
    if (change.newPath != null) {
      result = await _repo.storePhoto(change.newPath!, prefix: prefix);
    } else if (change.remove) {
      result = null;
    }
    if (old != null && old != result) await _repo.deletePhoto(old);
    return result;
  }
}
