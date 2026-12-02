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

  /// Volta ao estado vazio (ex.: ao sair da conta).
  void reset() {
    _profile = const UserProfile();
    _loading = true;
    notifyListeners();
  }

  /// Salva as informações de texto/cor e aplica as mudanças de imagem.
  ///
  /// Ordem segura: envia as imagens novas, salva o perfil e só então apaga
  /// as antigas. Se salvar falhar (ex.: [UsernameTakenException]), nada
  /// do perfil atual se perde.
  Future<void> save(
    UserProfile updated, {
    ImageChange photo = const ImageChange.keep(),
    ImageChange banner = const ImageChange.keep(),
  }) async {
    final oldPhoto = _profile.photoPath;
    final oldBanner = _profile.bannerPath;
    final photoPath = await _resolve(oldPhoto, photo, 'avatar');
    final bannerPath = await _resolve(oldBanner, banner, 'banner');

    final next = updated.copyWith(
      photoPath: photoPath,
      clearPhoto: photoPath == null,
      bannerPath: bannerPath,
      clearBanner: bannerPath == null,
    );

    try {
      await _repo.save(next);
    } catch (_) {
      // Desfaz os envios que não chegaram a ser usados.
      if (photoPath != null && photoPath != oldPhoto) {
        await _repo.deletePhoto(photoPath);
      }
      if (bannerPath != null && bannerPath != oldBanner) {
        await _repo.deletePhoto(bannerPath);
      }
      rethrow;
    }

    _profile = next;
    notifyListeners();

    if (oldPhoto != null && oldPhoto != photoPath) {
      await _repo.deletePhoto(oldPhoto);
    }
    if (oldBanner != null && oldBanner != bannerPath) {
      await _repo.deletePhoto(oldBanner);
    }
  }

  /// Caminho/URL final da imagem depois da mudança pedida.
  Future<String?> _resolve(String? old, ImageChange change, String prefix) async {
    if (change.newPath != null) {
      return _repo.storePhoto(change.newPath!, prefix: prefix);
    }
    return change.remove ? null : old;
  }
}
