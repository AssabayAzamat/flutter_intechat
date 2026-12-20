import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Interface languages. English strings are their own keys: a text with no
/// translation shows in English.
const kLanguages = [
  (code: 'en', name: 'English'),
  (code: 'ru', name: 'Русский'),
  (code: 'kk', name: 'Қазақша'),
];

const _ru = {
  'Home': 'Главная',
  'Chats': 'Чаты',
  'Events': 'События',
  'Channels': 'Каналы',
  'Me': 'Я',
  'Home feed': 'Главная',
  'Messages': 'Сообщения',
  'AI advisor': 'AI-советник',
  'My schedule': 'Моё расписание',
  'Notifications': 'Уведомления',
  'Change password': 'Сменить пароль',
  'Dark mode': 'Тёмная тема',
  'Language': 'Язык',
  'Sign out': 'Выйти',
  'Edit profile': 'Редактировать профиль',
  'View public profile': 'Публичный профиль',
  'Cancel': 'Отмена',
  'Save': 'Сохранить',
  'Search': 'Поиск',
  'Message': 'Написать',
  'Follow': 'Подписаться',
  'Following': 'Вы подписаны',
  'Join': 'Вступить',
  'Joined': 'Вы в канале',
  'Create': 'Создать',
  'Mark all read': 'Прочитать все',
  'New': 'Новое',
  'Coming up': 'Скоро',
  'Skills': 'Навыки',
  'About': 'О себе',
  'Upcoming': 'Предстоящие',
  'Live': 'В эфире',
  'Past': 'Прошедшие',
  'All': 'Все',
  'People': 'Люди',
  'Host event': 'Создать событие',
  'Host an event': 'Новое событие',
  'Publish event': 'Опубликовать',
  'Preview': 'Предпросмотр',
  'Length': 'Длительность',
  'Update password': 'Обновить пароль',
  'Display name': 'Имя',
  'Username': 'Имя пользователя',
  'Bio': 'О себе',
  'Headline': 'Должность',
  'Change photo': 'Сменить фото',
  'Back': 'Назад',
  'Sign in': 'Войти',
  'Feed': 'Лента',
  'Community': 'Сообщество',
  'New post': 'Новая запись',
  'Post': 'Запись',
  'Posts': 'Записи',
  'Job': 'Вакансия',
  'Jobs': 'Вакансии',
  'Publish': 'Опубликовать',
  'Delete': 'Удалить',
  'See all': 'Все',
  'Thread': 'Обсуждение',
  'Solved': 'Решено',
  'Mark as solved': 'Отметить решённым',
  'Reply': 'Ответить',
  'Lounges': 'Голосовые комнаты',
  'New lounge': 'Новая комната',
  'Leave': 'Выйти',
  'Close': 'Закрыть',
  'Try again': 'Повторить',
  'Calling…': 'Вызов…',
  'Connecting…': 'Подключение…',
  'Connected': 'На связи',
  'is calling': 'звонит',
  'Accept': 'Принять',
  'Decline': 'Отклонить',
  'Event reminders': 'Напоминания о событиях',
  '15 minutes before an event you starred':
      'За 15 минут до события с вашей звёздочкой',
};

const _kk = {
  'Home': 'Басты бет',
  'Chats': 'Чаттар',
  'Events': 'Іс-шаралар',
  'Channels': 'Арналар',
  'Me': 'Мен',
  'Home feed': 'Басты бет',
  'Messages': 'Хабарламалар',
  'AI advisor': 'AI-кеңесші',
  'My schedule': 'Менің кестем',
  'Notifications': 'Хабарландырулар',
  'Change password': 'Құпиясөзді өзгерту',
  'Dark mode': 'Қараңғы тақырып',
  'Language': 'Тіл',
  'Sign out': 'Шығу',
  'Edit profile': 'Профильді өңдеу',
  'View public profile': 'Ашық профиль',
  'Cancel': 'Бас тарту',
  'Save': 'Сақтау',
  'Search': 'Іздеу',
  'Message': 'Жазу',
  'Follow': 'Жазылу',
  'Following': 'Жазылғансыз',
  'Join': 'Қосылу',
  'Joined': 'Арнадасыз',
  'Create': 'Құру',
  'Mark all read': 'Барлығын оқу',
  'New': 'Жаңа',
  'Coming up': 'Жақында',
  'Skills': 'Дағдылар',
  'About': 'Өзі туралы',
  'Upcoming': 'Алдағы',
  'Live': 'Тікелей эфир',
  'Past': 'Өткен',
  'All': 'Барлығы',
  'People': 'Адамдар',
  'Host event': 'Іс-шара құру',
  'Host an event': 'Жаңа іс-шара',
  'Publish event': 'Жариялау',
  'Preview': 'Алдын ала қарау',
  'Length': 'Ұзақтығы',
  'Update password': 'Құпиясөзді жаңарту',
  'Display name': 'Аты',
  'Username': 'Пайдаланушы аты',
  'Bio': 'Өзі туралы',
  'Headline': 'Лауазымы',
  'Change photo': 'Суретті ауыстыру',
  'Back': 'Артқа',
  'Sign in': 'Кіру',
  'Feed': 'Лента',
  'Community': 'Қауымдастық',
  'New post': 'Жаңа жазба',
  'Post': 'Жазба',
  'Posts': 'Жазбалар',
  'Job': 'Вакансия',
  'Jobs': 'Вакансиялар',
  'Publish': 'Жариялау',
  'Delete': 'Жою',
  'See all': 'Барлығы',
  'Thread': 'Талқылау',
  'Solved': 'Шешілді',
  'Mark as solved': 'Шешілді деп белгілеу',
  'Reply': 'Жауап беру',
  'Lounges': 'Дауыстық бөлмелер',
  'New lounge': 'Жаңа бөлме',
  'Leave': 'Шығу',
  'Close': 'Жабу',
  'Try again': 'Қайталау',
  'Calling…': 'Қоңырау…',
  'Connecting…': 'Қосылуда…',
  'Connected': 'Байланыста',
  'is calling': 'қоңырау шалып жатыр',
  'Accept': 'Қабылдау',
  'Decline': 'Қабылдамау',
  'Event reminders': 'Іс-шара туралы еске салу',
  '15 minutes before an event you starred':
      'Жұлдызша қойған іс-шараға 15 минут қалғанда',
};

const _tables = {'ru': _ru, 'kk': _kk};

/// [text] in the language [code]; English when there is no translation.
String translate(String text, String code) => _tables[code]?[text] ?? text;

extension Translate on BuildContext {
  /// Registers a dependency on the locale, so a language change rebuilds.
  String tr(String text) =>
      translate(text, Localizations.localeOf(this).languageCode);
}

/// The language the user picked; follows the device until they do.
class LocaleNotifier extends ChangeNotifier {
  static const _key = 'language';
  SharedPreferences? _prefs;
  String? _code;

  LocaleNotifier() {
    _load();
  }

  String? get code => _code;

  /// Null: let the device decide.
  Locale? get locale => _code == null ? null : Locale(_code!);

  Future<void> _load() async {
    _prefs = await SharedPreferences.getInstance();
    final saved = _prefs?.getString(_key);
    if (saved != null && kLanguages.any((l) => l.code == saved)) {
      _code = saved;
      notifyListeners();
    }
  }

  Future<void> select(String code) async {
    _code = code;
    await _prefs?.setString(_key, code);
    notifyListeners();
  }
}
