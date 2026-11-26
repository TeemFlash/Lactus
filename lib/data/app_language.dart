enum AppLanguage {
  ru,
  en;

  String text(String ru, String en) => this == AppLanguage.ru ? ru : en;
}
