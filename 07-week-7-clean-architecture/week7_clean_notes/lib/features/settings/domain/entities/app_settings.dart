class AppSettings {
  const AppSettings({
    this.darkMode = false,
    this.lastOpenedAt,
  });

  final bool darkMode;
  final String? lastOpenedAt;
}
