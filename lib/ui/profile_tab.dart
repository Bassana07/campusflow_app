import 'package:campusflow_models/campusflow_models.dart';
import 'package:flutter/material.dart';

import '../state/deadlines_controller.dart';
import 'theme.dart';
import 'widgets/app_logo.dart';
import 'widgets/load_gate.dart';
import 'widgets/section_header.dart';

/// Onglet « Moi » : profil, statistiques, réglages des rappels et de
/// l'affichage, à propos.
class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key, required this.controller});

  final DeadlinesController controller;

  static const String appVersion = '1.0.0';

  @override
  Widget build(BuildContext context) {
    return LoadGate(
      controller: controller,
      builder: (context) {
        final c = controller;
        final theme = Theme.of(context);
        final defaults = c.defaultReminders;

        return ListView(
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            _ProfileCard(controller: c),
            const SectionHeader(label: 'Statistiques'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: _StatBox(
                      value: '${c.doneCount}/${c.totalCount}',
                      label: 'faites',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _StatBox(value: '${c.overdueCount}', label: 'en retard'),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _StatBox(value: '${c.courses.length}', label: 'cours'),
                  ),
                ],
              ),
            ),
            const SectionHeader(label: 'Rappels'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                'Rappels cochés par défaut pour les nouvelles tâches '
                '(modifiables tâche par tâche).',
                style: theme.textTheme.bodyMedium?.copyWith(color: Wf.muted),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Wrap(
                spacing: 8,
                children: [
                  FilterChip(
                    label: const Text('La veille à 18h'),
                    selected: defaults.contains(Reminder.dayBefore),
                    onSelected: (v) => c.setDefaultReminders(
                      _with(defaults, Reminder.dayBefore, v),
                    ),
                  ),
                  FilterChip(
                    label: const Text('Le jour même à 8h'),
                    selected: defaults.contains(Reminder.dayOf),
                    onSelected: (v) => c.setDefaultReminders(
                      _with(defaults, Reminder.dayOf, v),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      final granted = await c.requestNotificationPermission();
                      messenger.hideCurrentSnackBar();
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(
                            granted
                                ? 'Notifications autorisées'
                                : 'Notifications refusées : activez-les dans '
                                    'les réglages Android de l’appli.',
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.notifications_active_outlined),
                    label: const Text('Autoriser'),
                  ),
                  OutlinedButton.icon(
                    onPressed: c.sendTestNotification,
                    icon: const Icon(Icons.send_outlined),
                    label: const Text('Notification d’essai'),
                  ),
                ],
              ),
            ),
            const SectionHeader(label: 'Affichage'),
            SwitchListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              title: const Text('Grille de repérage'),
              subtitle: const Text('Quadrillage de 8 dp en arrière-plan (wireframe)'),
              value: c.showGrid,
              onChanged: c.setShowGrid,
            ),
            const SectionHeader(label: 'À propos'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  const AppLogo(size: 64),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('CampusFlow', style: theme.textTheme.titleMedium),
                        Text(
                          'Version $appVersion',
                          style: theme.textTheme.bodySmall?.copyWith(color: Wf.muted),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Vos données restent sur cet appareil (SQLite). '
                          'Aucun compte, aucun réseau.',
                          style: theme.textTheme.bodySmall?.copyWith(color: Wf.muted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  static Set<Reminder> _with(Set<Reminder> current, Reminder r, bool on) {
    final next = Set.of(current);
    if (on) {
      next.add(r);
    } else {
      next.remove(r);
    }
    return next;
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.controller});

  final DeadlinesController controller;

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  Future<void> _edit(BuildContext context, User user) async {
    final result = await showDialog<(String, String)>(
      context: context,
      builder: (_) => _ProfileDialog(user: user),
    );
    if (result != null) {
      await controller.updateProfile(name: result.$1, email: result.$2);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = controller.user;
    final name = user?.name ?? 'Étudiant';
    final email = user?.email ?? '';

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Wf.paper,
        border: Border.all(color: Wf.line),
        borderRadius: BorderRadius.circular(Wf.radius),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: Wf.accent,
            foregroundColor: Colors.white,
            child: Text(
              _initials(name),
              style: theme.textTheme.titleMedium?.copyWith(color: Colors.white),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: theme.textTheme.titleMedium),
                if (email.isNotEmpty)
                  Text(
                    email,
                    style: theme.textTheme.bodySmall?.copyWith(color: Wf.muted),
                  ),
              ],
            ),
          ),
          if (user != null)
            IconButton(
              tooltip: 'Modifier le profil',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => _edit(context, user),
            ),
        ],
      ),
    );
  }
}

class _ProfileDialog extends StatefulWidget {
  const _ProfileDialog({required this.user});

  final User user;

  @override
  State<_ProfileDialog> createState() => _ProfileDialogState();
}

class _ProfileDialogState extends State<_ProfileDialog> {
  late final TextEditingController _name =
      TextEditingController(text: widget.user.name);
  late final TextEditingController _email =
      TextEditingController(text: widget.user.email);

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Mon profil'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _name,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(labelText: 'Nom'),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'E-mail'),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Annuler'),
        ),
        FilledButton(
          onPressed: _name.text.trim().isEmpty
              ? null
              : () => Navigator.of(context).pop((_name.text, _email.text)),
          child: const Text('Enregistrer'),
        ),
      ],
    );
  }
}

class _StatBox extends StatelessWidget {
  const _StatBox({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: Wf.paper,
        border: Border.all(color: Wf.line),
        borderRadius: BorderRadius.circular(Wf.radius),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(color: Wf.muted),
          ),
        ],
      ),
    );
  }
}
