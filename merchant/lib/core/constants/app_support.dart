/// In-app support contact (Settings → About / subscription expired).
class AppSupport {
  AppSupport._();

  static const whatsappDisplay = 'WhatsApp 02059725770';
  static const whatsappNumber = '02059725770';

  /// Laos 020… → wa.me uses +85620…
  static const whatsappUrl = 'https://wa.me/8562059725770';

  /// Prefer session value from AdminConfig.SUPPORT_WHATSAPP; fall back to app default.
  static String contactDisplay([String? sessionWhatsapp]) {
    final raw = (sessionWhatsapp ?? '').trim();
    if (raw.isEmpty) {
      return whatsappDisplay;
    }
    if (raw.toLowerCase().startsWith('whatsapp')) {
      return raw;
    }
    return 'WhatsApp $raw';
  }
}
