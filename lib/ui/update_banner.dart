import 'package:flutter/material.dart';

import '../updater.dart';
import 'theme.dart';

/// Ao abrir a app, procura uma versão nova no GitHub. Se houver, mostra um
/// aviso com o botão "Atualizar"; senão, não ocupa espaço nenhum.
class UpdateBanner extends StatefulWidget {
  const UpdateBanner({super.key});

  @override
  State<UpdateBanner> createState() => _UpdateBannerState();
}

class _UpdateBannerState extends State<UpdateBanner> {
  AppUpdate? _update;
  bool _dismissed = false;

  @override
  void initState() {
    super.initState();
    checkForUpdate().then((u) {
      if (mounted && u != null) setState(() => _update = u);
    });
  }

  Future<void> _download() async {
    final ok = await _update!.download();
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível abrir o download')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final u = _update;
    if (u == null || _dismissed) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 8, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.system_update_rounded,
                    color: AppColors.violet,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Nova versão disponível',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsets.only(left: 34, right: 8),
                child: Text(
                  u.notes.isEmpty ? 'Versão ${u.version}' : u.notes,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => setState(() => _dismissed = true),
                    child: const Text('Depois'),
                  ),
                  const SizedBox(width: 4),
                  FilledButton.icon(
                    icon: const Icon(Icons.download_rounded),
                    label: const Text('Atualizar'),
                    onPressed: _download,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
