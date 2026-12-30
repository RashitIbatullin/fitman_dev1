import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';

/// Попап выбора клиента с поиском по ФИО, телефону и email.
///
/// Возвращает `null` при отмене, пустую строку для «Все клиенты»
/// или идентификатор выбранного клиента.
class ClientSearchDialog extends StatefulWidget {
  const ClientSearchDialog({
    super.key,
    required this.clients,
    this.selectedClientId,
  });

  final List<User> clients;
  final String? selectedClientId;

  @override
  State<ClientSearchDialog> createState() => _ClientSearchDialogState();
}

class _ClientSearchDialogState extends State<ClientSearchDialog> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _searchText(User user) {
    return [
      user.fullName,
      user.phone ?? '',
      user.email ?? '',
    ].join(' ').toLowerCase();
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    final filtered = query.isEmpty
        ? widget.clients
        : widget.clients
              .where((client) => _searchText(client).contains(query))
              .toList();
    final theme = Theme.of(context);
    return AlertDialog(
      key: const ValueKey('client-search-dialog'),
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 24),
      title: const Text('Выбрать клиента'),
      content: SizedBox(
        width: 460,
        height: MediaQuery.sizeOf(context).height * 0.55,
        child: Column(
          children: [
            TextField(
              key: const ValueKey('client-search-field'),
              controller: _searchController,
              autofocus: true,
              decoration: InputDecoration(
                labelText: 'Поиск по ФИО, телефону или email',
                prefixIcon: const Icon(Icons.search),
                border: const OutlineInputBorder(),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Очистить поиск',
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                      ),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.builder(
                itemCount: filtered.length + 1,
                itemBuilder: (context, index) {
                  if (index == 0) {
                    final selected = widget.selectedClientId == null;
                    return ListTile(
                      key: const ValueKey('client-search-all'),
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor:
                            theme.colorScheme.surfaceContainerHighest,
                        child: Icon(
                          Icons.groups_outlined,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      title: const Text('Все клиенты'),
                      trailing: selected
                          ? const Icon(Icons.check_circle)
                          : null,
                      onTap: () => Navigator.of(context).pop(''),
                    );
                  }
                  final client = filtered[index - 1];
                  final selected = client.id == widget.selectedClientId;
                  final contacts = [
                    client.phone,
                    client.email,
                  ].whereType<String>().where((value) => value.isNotEmpty);
                  return ListTile(
                    key: ValueKey('client-search-option-${client.id}'),
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      child: Text(
                        client.fullName.isEmpty
                            ? '?'
                            : client.fullName.substring(0, 1).toUpperCase(),
                      ),
                    ),
                    title: Text(client.fullName),
                    subtitle: contacts.isEmpty
                        ? null
                        : Text(
                            contacts.join(' · '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                    trailing: selected ? const Icon(Icons.check_circle) : null,
                    onTap: () => Navigator.of(context).pop(client.id),
                  );
                },
              ),
            ),
            if (filtered.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Клиенты не найдены',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Отмена'),
        ),
      ],
    );
  }
}
