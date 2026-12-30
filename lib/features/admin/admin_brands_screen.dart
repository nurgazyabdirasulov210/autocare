import 'package:flutter/material.dart';

import '../../app/di/injection.dart';
import 'admin_repository.dart';

class AdminBrandsScreen extends StatelessWidget {
  const AdminBrandsScreen({super.key});

  Future<void> edit(BuildContext context, AdminRepository repo,
      {String? id,
      String? initialName,
      List<String> initialModels = const []}) async {
    final name = TextEditingController(text: initialName);
    final models = TextEditingController(text: initialModels.join(', '));
    String? error;
    bool saving = false;
    await showDialog<void>(
      context: context,
      builder: (dialog) => StatefulBuilder(
          builder: (dialog, update) => AlertDialog(
                title: const Text('Марка и модели'),
                content: Column(mainAxisSize: MainAxisSize.min, children: [
                  TextField(
                      controller: name,
                      decoration: const InputDecoration(labelText: 'Марка')),
                  TextField(
                      controller: models,
                      decoration: const InputDecoration(
                          labelText: 'Модели через запятую')),
                  if (error != null) Text(error!),
                ]),
                actions: [
                  if (id != null)
                    TextButton(
                        onPressed: saving
                            ? null
                            : () async {
                                update(() => saving = true);
                                try {
                                  await repo.deleteBrand(id);
                                  if (dialog.mounted) Navigator.pop(dialog);
                                } catch (e) {
                                  if (dialog.mounted) {
                                    update(() {
                                      saving = false;
                                      error = e.toString();
                                    });
                                  }
                                }
                              },
                        child: const Text('Удалить')),
                  FilledButton(
                      onPressed: saving
                          ? null
                          : () async {
                              final list = models.text
                                  .split(',')
                                  .map((s) => s.trim())
                                  .where((s) => s.isNotEmpty)
                                  .toSet()
                                  .toList();
                              if (name.text.trim().isEmpty || list.isEmpty) {
                                update(() => error =
                                    'Укажите марку и хотя бы одну модель');
                                return;
                              }
                              update(() => saving = true);
                              try {
                                await repo.saveBrand(name.text.trim(), list,
                                    id: id);
                                if (dialog.mounted) Navigator.pop(dialog);
                              } catch (e) {
                                if (dialog.mounted) {
                                  update(() {
                                    saving = false;
                                    error = e.toString();
                                  });
                                }
                              }
                            },
                      child: const Text('Сохранить')),
                ],
              )),
    );
    name.dispose();
    models.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final repo = getIt<AdminRepository>();
    return Scaffold(
      appBar: AppBar(title: const Text('Марки и модели')),
      floatingActionButton: FloatingActionButton(
          onPressed: () => edit(context, repo), child: const Icon(Icons.add)),
      body: StreamBuilder(
        stream: repo.brands(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Ошибка загрузки'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final docs = snapshot.data!.docs;
          if (docs.isEmpty) {
            return const Center(child: Text('Добавьте первую марку'));
          }
          return ListView(children: [
            for (final d in docs)
              ListTile(
                title: Text(d.data()['name'] as String),
                subtitle: Text((d.data()['models'] as List).join(', ')),
                onTap: () => edit(context, repo,
                    id: d.id,
                    initialName: d.data()['name'] as String,
                    initialModels:
                        List<String>.from(d.data()['models'] as List)),
              ),
          ]);
        },
      ),
    );
  }
}
