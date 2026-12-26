import 'package:fitman_app/services/api_service.dart';
import 'package:flutter/material.dart';

/// Аватар сотрудника в шапке чата «Мой менеджер/тренер/инструктор».
/// Поддерживает относительные пути фото (`/uploads/...`) и показывает
/// иконку-заглушку, если фото нет или оно не загрузилось.
class StaffChatAvatar extends StatelessWidget {
  const StaffChatAvatar({super.key, required this.photoUrl});

  final String? photoUrl;

  @override
  Widget build(BuildContext context) {
    final url = photoUrl?.trim();
    final hasPhoto = url != null && url.isNotEmpty;
    return CircleAvatar(
      radius: 40,
      child: ClipOval(
        child: !hasPhoto
            ? const Icon(Icons.person)
            : Image.network(
                _resolveUrl(url),
                width: 80,
                height: 80,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    const Icon(Icons.person),
              ),
      ),
    );
  }

  String _resolveUrl(String value) {
    if (value.startsWith('http')) return value;
    return Uri.parse(ApiService.baseUrl).replace(path: value).toString();
  }
}
