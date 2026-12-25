import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_text_styles.dart';
import '../l10n/strings.dart';
import '../services/app_state.dart';
import '../services/notification_service.dart';
import '../services/rate_prompt.dart';
import 'store_screen.dart';

/// Endônimos para o seletor de idioma (os não listados mostram o código).
const _endonyms = <String, String>{
  'pt': 'Português', 'en': 'English', 'es': 'Español', 'fr': 'Français',
  'de': 'Deutsch', 'it': 'Italiano', 'nl': 'Nederlands', 'pl': 'Polski',
  'ru': 'Русский', 'uk': 'Українська', 'tr': 'Türkçe', 'ar': 'العربية',
  'fa': 'فارسی', 'he': 'עברית', 'hi': 'हिन्दी', 'bn': 'বাংলা', 'ur': 'اردو',
  'ta': 'தமிழ்', 'te': 'తెలుగు', 'id': 'Bahasa Indonesia', 'ms': 'Bahasa Melayu',
  'th': 'ไทย', 'vi': 'Tiếng Việt', 'fil': 'Filipino', 'ja': '日本語',
  'ko': '한국어', 'zh': '中文', 'sw': 'Kiswahili', 'el': 'Ελληνικά',
  'sv': 'Svenska', 'ro': 'Română', 'hu': 'Magyar', 'cs': 'Čeština',
};

String _langName(String code) => _endonyms[code] ?? code.toUpperCase();

/// Configurações: preferências reais (idioma, notificações, tema, tamanho da
/// fonte) + ações gerais (sobre, compartilhar, avaliar, privacidade, termos).
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = T.of(context);
    final p = Palette.of(context);
    final state = context.watch<AppState>();

    final themeLabel = switch (state.themeMode) {
      ThemeMode.light => t.themeLight,
      ThemeMode.dark => t.themeDark,
      ThemeMode.system => t.themeSystem,
    };
    final fontLabel = state.fontScale <= 0.95
        ? t.fontSmall
        : state.fontScale >= 1.1
            ? t.fontLarge
            : t.fontDefault;
    final langLabel =
        state.localeCode == null ? t.systemDefault : _langName(state.localeCode!);

    return Scaffold(
      appBar: AppBar(title: Text(t.settingsTitle), backgroundColor: p.bg),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.screenPadding,
            AppSpacing.x2, AppSpacing.screenPadding, AppSpacing.x7),
        children: [
          _SectionLabel(t.preferences),
          _Tile(
            icon: LucideIcons.globe,
            label: t.language,
            value: langLabel,
            onTap: () => _pickLanguage(context, state),
          ),
          _SwitchTile(
            icon: LucideIcons.bell,
            label: t.notificationsLabel,
            desc: t.notificationsDesc,
            value: state.notificationsOn,
            onChanged: (v) => _toggleNotifications(context, v),
          ),
          _Tile(
            icon: LucideIcons.moon,
            label: t.theme,
            value: themeLabel,
            onTap: () => _pickTheme(context, state),
          ),
          _Tile(
            icon: LucideIcons.type,
            label: t.fontSize,
            value: fontLabel,
            onTap: () => _pickFont(context, state),
          ),
          const SizedBox(height: AppSpacing.x4),
          _SectionLabel(t.general),
          // Convite p/ a página do desenvolvedor na Play (só PT — diretriz i18n).
          if (t.isPt) const _MoreAppsCard(),
          if (!state.adsRemoved)
            _Tile(
              icon: LucideIcons.ban,
              label: t.removeAdsTitle,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const StoreScreen()),
              ),
            ),
          _Tile(
            icon: LucideIcons.info,
            label: t.about,
            onTap: () => showAboutDialog(
              context: context,
              applicationName: t.appName,
              applicationVersion: '1.0.0',
              applicationLegalese: '© ${DateTime.now().year} ${t.appName}',
            ),
          ),
          _Tile(
            icon: LucideIcons.share2,
            label: t.shareApp,
            onTap: () => SharePlus.instance.share(
              ShareParams(text: '${t.appName} — ${t.appSubtitle}'),
            ),
          ),
          _Tile(
            icon: LucideIcons.star,
            label: t.rateApp,
            onTap: () => RatePrompt.openReview(),
          ),
          _Tile(
            icon: LucideIcons.shield,
            label: t.privacy,
            onTap: () => _openInfo(context, t.privacy, t.privacyBody),
          ),
          _Tile(
            icon: LucideIcons.fileText,
            label: t.terms,
            onTap: () => _openInfo(context, t.terms, t.termsBody),
          ),
          const SizedBox(height: AppSpacing.x4),
          _SectionLabel('Outros apps'),
          _CrossPromoSection(packageId: 'com.salmododia.salmo'),
          const SizedBox(height: AppSpacing.x5),
          Center(
            child: Text('${t.version} 1.0.0',
                style: AppTextStyles.caption.copyWith(color: p.textSecondary)),
          ),
        ],
      ),
    );
  }

  Future<void> _pickTheme(BuildContext context, AppState state) async {
    final t = T.of(context);
    final choice = await _chooser<ThemeMode>(
      context,
      title: t.theme,
      options: [
        (ThemeMode.system, t.themeSystem),
        (ThemeMode.light, t.themeLight),
        (ThemeMode.dark, t.themeDark),
      ],
      current: state.themeMode,
    );
    if (choice != null) state.setThemeMode(choice);
  }

  Future<void> _pickFont(BuildContext context, AppState state) async {
    final t = T.of(context);
    final choice = await _chooser<double>(
      context,
      title: t.fontSize,
      options: [
        (0.9, t.fontSmall),
        (1.0, t.fontDefault),
        (1.15, t.fontLarge),
      ],
      current: state.fontScale,
    );
    if (choice != null) state.setFontScale(choice);
  }

  Future<void> _pickLanguage(BuildContext context, AppState state) async {
    const systemSentinel = '__system__';
    final t = T.of(context);
    final options = <(String, String)>[
      (systemSentinel, t.systemDefault),
      for (final code in T.uiLanguages) (code, _langName(code)),
    ];
    final choice = await _chooser<String>(
      context,
      title: t.language,
      options: options,
      current: state.localeCode ?? systemSentinel,
    );
    if (choice == null) return; // dispensado
    state.setLocaleCode(choice == systemSentinel ? null : choice);
  }

  Future<void> _toggleNotifications(BuildContext context, bool on) async {
    final t = T.of(context);
    final state = context.read<AppState>();
    if (on) {
      final granted = await NotificationService.instance.requestPermission();
      if (!granted) return; // sem permissão: mantém desligado
      await NotificationService.instance.scheduleDaily(
        title: t.appName,
        body: t.notifBody,
      );
      state.setNotificationsOn(true);
    } else {
      await NotificationService.instance.cancelDaily();
      state.setNotificationsOn(false);
    }
  }

  Future<void> _openInfo(BuildContext context, String title, String body) {
    return Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => _InfoScreen(title: title, body: body)),
    );
  }
}

Future<E?> _chooser<E>(
  BuildContext context, {
  required String title,
  required List<(E, String)> options,
  required E current,
}) {
  final p = Palette.of(context);
  return showModalBottomSheet<E>(
    context: context,
    backgroundColor: p.surface,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.7),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: Text(title,
                  style: AppTextStyles.sectionTitle
                      .copyWith(color: p.textPrimary)),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final (value, label) in options)
                    ListTile(
                      onTap: () => Navigator.pop(ctx, value),
                      title: Text(label,
                          style: AppTextStyles.body
                              .copyWith(color: p.textPrimary)),
                      trailing: value == current
                          ? const Icon(LucideIcons.check,
                              color: AppColors.gold, size: 20)
                          : null,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Card-convite "Mais apps da Beggins": abre a página do desenvolvedor na
/// Play Store (Beggins Apps — link oficial do site bruuhviiper).
class _MoreAppsCard extends StatelessWidget {
  const _MoreAppsCard();

  static final Uri _devPage = Uri.parse(
      'https://play.google.com/store/apps/dev?id=8914127458301875694');

  @override
  Widget build(BuildContext context) {
    final t = T.of(context);
    final p = Palette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: p.surface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () =>
              launchUrl(_devPage, mode: LaunchMode.externalApplication),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadii.card),
              border: Border.all(color: AppColors.azure.withValues(alpha: 0.55)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.azure.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(LucideIcons.store,
                      size: 20, color: AppColors.azure),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t.moreAppsTitle,
                          style: AppTextStyles.body
                              .copyWith(color: p.textPrimary)),
                      Text(t.moreAppsDesc,
                          style: AppTextStyles.caption
                              .copyWith(color: p.textSecondary)),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Icon(LucideIcons.chevronRight,
                    size: 18, color: p.textSecondary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;
  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 10, 4, 10),
      child: Text(text,
          style: AppTextStyles.overline.copyWith(color: p.textSecondary)),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.label,
    this.value,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: p.surface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadii.card),
              border: Border.all(color: p.border),
            ),
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                Icon(icon, size: 20, color: AppColors.gold),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(label,
                      style: AppTextStyles.body.copyWith(color: p.textPrimary)),
                ),
                if (value != null)
                  Text(value!,
                      style: AppTextStyles.caption
                          .copyWith(color: p.textSecondary)),
                const SizedBox(width: 6),
                Icon(LucideIcons.chevronRight,
                    size: 18, color: p.textSecondary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SwitchTile extends StatelessWidget {
  const _SwitchTile({
    required this.icon,
    required this.label,
    required this.desc,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String label;
  final String desc;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(AppRadii.card),
          border: Border.all(color: p.border),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        child: Row(
          children: [
            Icon(icon, size: 20, color: AppColors.gold),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style:
                          AppTextStyles.body.copyWith(color: p.textPrimary)),
                  Text(desc,
                      style: AppTextStyles.caption
                          .copyWith(color: p.textSecondary)),
                ],
              ),
            ),
            Switch(
              value: value,
              onChanged: onChanged,
              activeThumbColor: AppColors.bg,
              activeTrackColor: AppColors.gold,
            ),
          ],
        ),
      ),
    );
  }
}

/// Página de Política de Privacidade / Termos (texto real, traduzido).
class _InfoScreen extends StatelessWidget {
  const _InfoScreen({required this.title, required this.body});
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final t = T.of(context);
    final p = Palette.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(title), backgroundColor: p.bg),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          Text(
            '${t.appName}\n\n$body',
            style: AppTextStyles.body.copyWith(
                color: p.textSecondary, height: 1.5),
          ),
        ],
      ),
    );
  }
}

// ── Cross-promo widgets ────────────────────────────────────────────────────

class _F {
  final String n, d, pkg;
  final IconData ic;
  final Color col;
  final String? badge;
  const _F(this.n, this.d, this.pkg, this.ic, this.col, {this.badge});
  String get url => 'https://play.google.com/store/apps/details?id=$pkg';
}

const _promo = [
  _F('Calendário 2027', 'Feriados e datas do novo ano',
    'com.calendarioferiados.calendario', Icons.calendar_month_rounded, Color(0xFF0D9488), badge: '2027'),
  _F('Versículo do Dia', 'Palavras da Bíblia todo dia',
    'com.frasesbiblicas.frases_biblicas', Icons.menu_book_rounded, Color(0xFF7C3AED)),
  _F('Frases do Dia', 'Uma frase inspiradora a cada dia',
    'com.frasesdiarias.frases_diarias', Icons.format_quote_rounded, Color(0xFFF59E0B)),
  _F('Salmo do Dia', 'Salmos para fortalecer o espírito',
    'com.salmododia.salmo', Icons.spa_rounded, Color(0xFF059669)),
  _F('Bom Dia, Boa Tarde e Boa Noite', 'Mensagens para todo momento',
    'com.mensagens.mensagens', Icons.wb_sunny_rounded, Color(0xFFEA580C)),
];

class _CrossPromoSection extends StatelessWidget {
  final String packageId;
  const _CrossPromoSection({required this.packageId});

  Future<void> _open(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final featured = _promo.where((a) => a.pkg != packageId).toList();
    if (featured.isEmpty) return const SizedBox.shrink();
    final hero = featured[0];
    final cards = featured.sublist(1);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
          child: GestureDetector(
            onTap: () => _open(hero.url),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [hero.col, hero.col.withValues(alpha: 0.75)],
                  begin: Alignment.topLeft, end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(18),
                boxShadow: [BoxShadow(color: hero.col.withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 4))],
              ),
              child: Row(
                children: [
                  Container(
                    width: 48, height: 48,
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(12)),
                    child: Icon(hero.ic, color: Colors.white, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (hero.badge != null)
                          Container(
                            margin: const EdgeInsets.only(bottom: 4),
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.25), borderRadius: BorderRadius.circular(20)),
                            child: Text(hero.badge!, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
                          ),
                        Text(hero.n, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w800, height: 1.2)),
                        const SizedBox(height: 2),
                        Text(hero.d, style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 11.5)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                    child: Text('Ver', style: TextStyle(color: hero.col, fontWeight: FontWeight.w700, fontSize: 12)),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (cards.isNotEmpty) ...[
          const SizedBox(height: 12),
          SizedBox(
            height: 148,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemCount: cards.length,
              itemBuilder: (_, i) {
                final a = cards[i];
                return GestureDetector(
                  onTap: () => _open(a.url),
                  child: Container(
                    width: 120,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.5)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 36, height: 36,
                          decoration: BoxDecoration(color: a.col.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(9)),
                          child: Icon(a.ic, color: a.col, size: 18),
                        ),
                        const SizedBox(height: 8),
                        Text(a.n, maxLines: 2, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, height: 1.2)),
                        const Spacer(),
                        Text('Baixar', style: TextStyle(fontSize: 10.5, color: a.col, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}