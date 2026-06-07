import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class AppLocalizations {
  final Locale locale;

  AppLocalizations(this.locale);

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static const Map<String, Map<String, String>> _t = {
    'ru': {
      'appTitle': 'Partner Cargo',
      'tagline': 'Доставка из Китая в Казахстан',
      'loading': 'Загрузка...',
      'error': 'Ошибка',
      'save': 'Сохранить',
      'cancel': 'Отмена',
      'retry': 'Повторить',
      'refresh': 'Обновить',
      'close': 'Закрыть',
      'navNews': 'Новости',
      'navTracking': 'Посылки',
      'navProfile': 'Профиль',
      'login': 'Вход',
      'welcome': 'Добро пожаловать',
      'enterCredentials': 'Введите данные, чтобы войти в аккаунт',
      'email': 'Email',
      'password': 'Пароль',
      'signIn': 'Войти',
      'forgotPassword': 'Забыли пароль?',
      'noAccount': 'Еще нет аккаунта? ',
      'register': 'Зарегистрируйтесь',
      'myParcels': 'Мои посылки',
      'searchHint': 'Введите трек-номер...',
      'noParcels': 'Посылок нет',
      'trackingCode': 'Трек',
      'status': 'Статус',
      'warehouse': 'Склад',
      'weight': 'Вес',
      'viewHistory': 'История',
      'deliveryCostCalc': 'Калькулятор стоимости',
      'weightKg': 'Вес (кг)',
      'costResult': 'Стоимость',
      'trackingHistory': 'История отслеживания',
      'noEvents': 'Событий пока нет',
      'currentStatus': 'Текущий статус',
      'parcelDelivered': 'Посылка выдана',
      'parcelInProgress': 'В пути',
      'lastUpdate': 'Последнее обновление',
      'profile': 'Профиль',
      'warehouseAddresses': 'Адреса складов в Китае',
      'changePassword': 'Сменить пароль',
      'logout': 'Выйти',
      'language': 'Язык',
      'copied': 'Адрес скопирован',
      's_created': 'Создана',
      's_in_transit': 'В пути',
      's_in_customs': 'На таможне',
      's_arrived_warehouse': 'На складе',
      's_arrived_at_pickup': 'В пункте выдачи',
      's_ready_for_pickup': 'Готова к выдаче',
      's_out_for_delivery': 'Доставляется',
      's_delivered': 'Выдана',
      's_canceled': 'Отменена',
      's_unknown': 'Нет данных',
      // Home
      'newsTitle': 'Новости',
      'newsSubtitle': 'Что нового в Partner Cargo',
      'newsLoadError': 'Ошибка загрузки новостей',
      'newsEmpty': 'Пока нет новостей',
      'heroBadge': 'PARTNER CARGO',
      'heroTitle': 'Доставка из Китая\nбыстрее, чем кажется',
      'heroDeliveryDays': '10–17 дней',
      'heroDeliveryLabel': 'срок доставки',
      'heroCities': '5+',
      'heroCitiesLabel': 'городов выдачи',
      'bentoTrack': 'Отследить',
      'bentoTrackSub': 'По трек-номеру',
      'bentoRates': 'Тарифы',
      'bentoRatesSub': 'Стоимость',
      'bentoSupport': 'Поддержка',
      'bentoSupportSub': '24/7',
      'bentoReferral': 'Реферал',
      'bentoReferralSub': 'Бонусы',
      // Rates sheet
      'ratesTitle': 'Тарифы',
      'ratesUsdNote': 'Цены указаны в долларах США.',
      'ratesAskWhatsApp': 'Уточнить тариф в WhatsApp',
      'ratesCatLight': 'Лёгкий товар (до 2 кг)',
      'ratesCatStandard': 'Стандартный (2–10 кг)',
      'ratesCatHeavy': 'Тяжёлый (10–50 кг)',
      'ratesCatBulky': 'Крупногабаритный',
      'ratesDays': '10–17 дней',
      // Support sheet
      'supportTitle': 'Поддержка',
      'supportCall': 'Позвонить',
      'supportChat247': 'Чат 24/7',
      'supportTelegram': 'Telegram',
      'supportEmail': 'Email',
      // Referral sheet
      'referralTitle': 'Реферальная программа',
      'referralHeadline': 'Приведи друга\n— получи бонус!',
      'referralBody': 'За каждого друга, который оформит первый заказ '
          'на сумму от 50\$, ты получаешь скидку 10\$ на следующую посылку.',
      'referralYourCode': 'Твой реферальный код',
      'referralCopied': '✓ Код скопирован!',
      'referralTapToCopy': 'Нажмите на код, чтобы скопировать',
      'referralShare': 'Поделиться с другом',
      // Notifications sheet
      'notificationsTitle': 'Уведомления',
      'notificationsMarkAll': 'Прочитать всё',
      'notificationsLoadError': 'Не удалось загрузить уведомления',
      'notificationsEmpty': 'Уведомлений пока нет',
      // Tracking
      'trackingSubtitle': 'Найдите посылку по трек-номеру',
      'addParcelButton': 'Добавить посылку',
      'attachParcelButton': 'Привязать посылку',
      'addParcelSubtitle': 'Введите трек-номер, который вам сообщил менеджер',
      'enterTrackHint': 'Например: CN-20240001',
      'enterTrackEmpty': 'Введите трек-номер',
      'yourParcels': 'Ваши посылки',
      'filterAll': 'Все',
      'filterInTransit': 'В пути',
      'filterAtWarehouse': 'На складе',
      'filterReady': 'Готово к выдаче',
      'filterDelivered': 'Выдано',
      'parcelsCountOne': '%d посылка',
      'parcelsCountFew': '%d посылки',
      'parcelsCountMany': '%d посылок',
      'account': 'Аккаунт',
      'addressMain': 'г. Шэньчжэнь, ул. Пиндуодуо, д. 15',
      'addressCat1': 'Категория 1: Шэньчжэнь, ул. Логистическая, д. 8',
      'addressCat2': 'Категория 2: Гуанчжоу, ул. Транспортная, д. 22',
      'addressCat3': 'Категория 3: Код склада 12345678',
    },
    'kk': {
      'appTitle': 'Partner Cargo',
      'tagline': 'Қытайдан Қазақстанға жеткізу',
      'loading': 'Жүктелуде...',
      'error': 'Қате',
      'save': 'Сақтау',
      'cancel': 'Бас тарту',
      'retry': 'Қайталау',
      'refresh': 'Жаңарту',
      'close': 'Жабу',
      'navNews': 'Жаңалықтар',
      'navTracking': 'Сәлемдемелер',
      'navProfile': 'Профиль',
      'login': 'Кіру',
      'welcome': 'Қош келдіңіз',
      'enterCredentials': 'Аккаунтқа кіру үшін деректерді енгізіңіз',
      'email': 'Email',
      'password': 'Құпия сөз',
      'signIn': 'Кіру',
      'forgotPassword': 'Құпия сөзді ұмыттыңыз ба?',
      'noAccount': 'Аккаунтыңыз жоқ па? ',
      'register': 'Тіркеліңіз',
      'myParcels': 'Менің сәлемдемелерім',
      'searchHint': 'Трек-нөмірді енгізіңіз...',
      'noParcels': 'Сәлемдеме жоқ',
      'trackingCode': 'Трек',
      'status': 'Күйі',
      'warehouse': 'Қойма',
      'weight': 'Салмақ',
      'viewHistory': 'Тарих',
      'deliveryCostCalc': 'Құнын есептеу',
      'weightKg': 'Салмақ (кг)',
      'costResult': 'Құны',
      'trackingHistory': 'Бақылау тарихы',
      'noEvents': 'Оқиғалар әзірге жоқ',
      'currentStatus': 'Қазіргі күйі',
      'parcelDelivered': 'Сәлемдеме берілді',
      'parcelInProgress': 'Жолда',
      'lastUpdate': 'Соңғы жаңарту',
      'profile': 'Профиль',
      'warehouseAddresses': 'Қытайдағы қойма мекенжайлары',
      'changePassword': 'Құпия сөзді өзгерту',
      'logout': 'Шығу',
      'language': 'Тіл',
      'copied': 'Мекенжай көшірілді',
      's_created': 'Жасалды',
      's_in_transit': 'Жолда',
      's_in_customs': 'Кеденде',
      's_arrived_warehouse': 'Қоймада',
      's_arrived_at_pickup': 'Беру пунктінде',
      's_ready_for_pickup': 'Алуға дайын',
      's_out_for_delivery': 'Жеткізілуде',
      's_delivered': 'Берілді',
      's_canceled': 'Болдырылмады',
      's_unknown': 'Дерек жоқ',
      // Home
      'newsTitle': 'Жаңалықтар',
      'newsSubtitle': 'Partner Cargo жаңалықтары',
      'newsLoadError': 'Жаңалықтарды жүктеу қатесі',
      'newsEmpty': 'Әзірше жаңалық жоқ',
      'heroBadge': 'PARTNER CARGO',
      'heroTitle': 'Қытайдан тез\nжеткізу',
      'heroDeliveryDays': '10–17 күн',
      'heroDeliveryLabel': 'жеткізу мерзімі',
      'heroCities': '5+',
      'heroCitiesLabel': 'беру қалалары',
      'bentoTrack': 'Бақылау',
      'bentoTrackSub': 'Трек-нөмір бойынша',
      'bentoRates': 'Тарифтер',
      'bentoRatesSub': 'Құны',
      'bentoSupport': 'Қолдау',
      'bentoSupportSub': '24/7',
      'bentoReferral': 'Реферал',
      'bentoReferralSub': 'Бонустар',
      'ratesTitle': 'Тарифтер',
      'ratesUsdNote': 'Бағалар АҚШ долларымен көрсетілген.',
      'ratesAskWhatsApp': 'WhatsApp-та тарифті нақтылау',
      'ratesCatLight': 'Жеңіл жүк (2 кг дейін)',
      'ratesCatStandard': 'Стандартты (2–10 кг)',
      'ratesCatHeavy': 'Ауыр (10–50 кг)',
      'ratesCatBulky': 'Көлемді жүк',
      'ratesDays': '10–17 күн',
      'supportTitle': 'Қолдау',
      'supportCall': 'Қоңырау шалу',
      'supportChat247': 'Чат 24/7',
      'supportTelegram': 'Telegram',
      'supportEmail': 'Email',
      'referralTitle': 'Реферал бағдарламасы',
      'referralHeadline': 'Досыңды шақыр —\nбонус ал!',
      'referralBody': '50\$-дан асатын алғашқы тапсырыс берген әр досың үшін '
          'келесі сәлемдемеңе 10\$ жеңілдік аласың.',
      'referralYourCode': 'Сіздің реферал кодыңыз',
      'referralCopied': '✓ Код көшірілді!',
      'referralTapToCopy': 'Кодты көшіру үшін басыңыз',
      'referralShare': 'Доспен бөлісу',
      'notificationsTitle': 'Хабарландырулар',
      'notificationsMarkAll': 'Барлығын оқу',
      'notificationsLoadError': 'Хабарландыруларды жүктеу қатесі',
      'notificationsEmpty': 'Хабарландыру әзірше жоқ',
      'trackingSubtitle': 'Трек-нөмір бойынша сәлемдемені табыңыз',
      'addParcelButton': 'Сәлемдеме қосу',
      'attachParcelButton': 'Сәлемдемені байлау',
      'addParcelSubtitle': 'Менеджер берген трек-нөмірді енгізіңіз',
      'enterTrackHint': 'Мысалы: CN-20240001',
      'enterTrackEmpty': 'Трек-нөмірді енгізіңіз',
      'yourParcels': 'Сіздің сәлемдемелеріңіз',
      'filterAll': 'Барлығы',
      'filterInTransit': 'Жолда',
      'filterAtWarehouse': 'Қоймада',
      'filterReady': 'Алуға дайын',
      'filterDelivered': 'Берілді',
      'parcelsCountOne': '%d сәлемдеме',
      'parcelsCountFew': '%d сәлемдеме',
      'parcelsCountMany': '%d сәлемдеме',
      'account': 'Аккаунт',
      'addressMain': 'Шэньчжэнь қ., Пиндуодуо к., 15',
      'addressCat1': '1-санат: Шэньчжэнь, Логистикалық к., 8',
      'addressCat2': '2-санат: Гуанчжоу, Көлік к., 22',
      'addressCat3': '3-санат: Қойма коды 12345678',
    },
    'en': {
      'appTitle': 'Partner Cargo',
      'tagline': 'Delivery from China to Kazakhstan',
      'loading': 'Loading...',
      'error': 'Error',
      'save': 'Save',
      'cancel': 'Cancel',
      'retry': 'Retry',
      'refresh': 'Refresh',
      'close': 'Close',
      'navNews': 'News',
      'navTracking': 'Parcels',
      'navProfile': 'Profile',
      'login': 'Sign In',
      'welcome': 'Welcome',
      'enterCredentials': 'Enter your credentials to sign in',
      'email': 'Email',
      'password': 'Password',
      'signIn': 'Sign In',
      'forgotPassword': 'Forgot password?',
      'noAccount': "Don't have an account? ",
      'register': 'Register',
      'myParcels': 'My parcels',
      'searchHint': 'Enter tracking number...',
      'noParcels': 'No parcels',
      'trackingCode': 'Track',
      'status': 'Status',
      'warehouse': 'Warehouse',
      'weight': 'Weight',
      'viewHistory': 'History',
      'deliveryCostCalc': 'Delivery cost calculator',
      'weightKg': 'Weight (kg)',
      'costResult': 'Cost',
      'trackingHistory': 'Tracking history',
      'noEvents': 'No events yet',
      'currentStatus': 'Current status',
      'parcelDelivered': 'Parcel delivered',
      'parcelInProgress': 'In progress',
      'lastUpdate': 'Last update',
      'profile': 'Profile',
      'warehouseAddresses': 'Warehouse addresses in China',
      'changePassword': 'Change password',
      'logout': 'Log out',
      'language': 'Language',
      'copied': 'Address copied',
      's_created': 'Created',
      's_in_transit': 'In transit',
      's_in_customs': 'In customs',
      's_arrived_warehouse': 'At warehouse',
      's_arrived_at_pickup': 'At pickup point',
      's_ready_for_pickup': 'Ready for pickup',
      's_out_for_delivery': 'Out for delivery',
      's_delivered': 'Delivered',
      's_canceled': 'Canceled',
      's_unknown': 'No data',
      'newsTitle': 'News',
      'newsSubtitle': "What's new at Partner Cargo",
      'newsLoadError': 'Failed to load news',
      'newsEmpty': 'No news yet',
      'heroBadge': 'PARTNER CARGO',
      'heroTitle': 'Delivery from China,\nfaster than you think',
      'heroDeliveryDays': '10–17 days',
      'heroDeliveryLabel': 'delivery time',
      'heroCities': '5+',
      'heroCitiesLabel': 'pickup cities',
      'bentoTrack': 'Track',
      'bentoTrackSub': 'By tracking number',
      'bentoRates': 'Rates',
      'bentoRatesSub': 'Pricing',
      'bentoSupport': 'Support',
      'bentoSupportSub': '24/7',
      'bentoReferral': 'Referral',
      'bentoReferralSub': 'Bonuses',
      'ratesTitle': 'Rates',
      'ratesUsdNote': 'Prices are listed in US dollars.',
      'ratesAskWhatsApp': 'Ask about rates on WhatsApp',
      'ratesCatLight': 'Light parcel (up to 2 kg)',
      'ratesCatStandard': 'Standard (2–10 kg)',
      'ratesCatHeavy': 'Heavy (10–50 kg)',
      'ratesCatBulky': 'Bulky cargo',
      'ratesDays': '10–17 days',
      'supportTitle': 'Support',
      'supportCall': 'Call',
      'supportChat247': '24/7 chat',
      'supportTelegram': 'Telegram',
      'supportEmail': 'Email',
      'referralTitle': 'Referral program',
      'referralHeadline': 'Invite a friend\n— get a bonus!',
      'referralBody': 'For every friend who places their first order of \$50+, '
          "you'll get a \$10 discount on your next parcel.",
      'referralYourCode': 'Your referral code',
      'referralCopied': '✓ Code copied!',
      'referralTapToCopy': 'Tap the code to copy',
      'referralShare': 'Share with a friend',
      'notificationsTitle': 'Notifications',
      'notificationsMarkAll': 'Mark all read',
      'notificationsLoadError': "Couldn't load notifications",
      'notificationsEmpty': 'No notifications yet',
      'trackingSubtitle': 'Find your parcel by tracking number',
      'addParcelButton': 'Add parcel',
      'attachParcelButton': 'Attach parcel',
      'addParcelSubtitle': 'Enter the tracking number your manager gave you',
      'enterTrackHint': 'For example: CN-20240001',
      'enterTrackEmpty': 'Enter a tracking number',
      'yourParcels': 'Your parcels',
      'filterAll': 'All',
      'filterInTransit': 'In transit',
      'filterAtWarehouse': 'At warehouse',
      'filterReady': 'Ready',
      'filterDelivered': 'Delivered',
      'parcelsCountOne': '%d parcel',
      'parcelsCountFew': '%d parcels',
      'parcelsCountMany': '%d parcels',
      'account': 'Account',
      'addressMain': 'Shenzhen, Pinduoduo St., 15',
      'addressCat1': 'Category 1: Shenzhen, Logisticheskaya St., 8',
      'addressCat2': 'Category 2: Guangzhou, Transportnaya St., 22',
      'addressCat3': 'Category 3: Warehouse code 12345678',
    },
  };

  String tr(String key) =>
      _t[locale.languageCode]?[key] ?? _t['ru']![key] ?? key;

  String statusLabel(String? raw) {
    if (raw == null || raw.isEmpty) return tr('s_unknown');
    final key = 's_$raw';
    return _t[locale.languageCode]?[key] ?? _t['ru']![key] ?? raw;
  }

  String formatDate(String? iso) {
    if (iso == null || iso.isEmpty) return '-';
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return '-';

    const monthsRu = [
      'янв',
      'фев',
      'мар',
      'апр',
      'май',
      'июн',
      'июл',
      'авг',
      'сен',
      'окт',
      'ноя',
      'дек',
    ];
    const monthsKk = [
      'қаң',
      'ақп',
      'нау',
      'сәу',
      'мам',
      'мау',
      'шіл',
      'там',
      'қыр',
      'қаз',
      'қар',
      'жел',
    ];
    const monthsEn = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    final months = locale.languageCode == 'kk'
        ? monthsKk
        : locale.languageCode == 'en'
        ? monthsEn
        : monthsRu;

    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}, $hh:$mm';
  }

  String get appTitle => tr('appTitle');
  String get tagline => tr('tagline');
  String get navNews => tr('navNews');
  String get navTracking => tr('navTracking');
  String get navProfile => tr('navProfile');
  String get login => tr('login');
  String get welcome => tr('welcome');
  String get enterCredentials => tr('enterCredentials');
  String get email => tr('email');
  String get password => tr('password');
  String get signIn => tr('signIn');
  String get forgotPassword => tr('forgotPassword');
  String get noAccount => tr('noAccount');
  String get register => tr('register');
  String get myParcels => tr('myParcels');
  String get searchHint => tr('searchHint');
  String get noParcels => tr('noParcels');
  String get viewHistory => tr('viewHistory');
  String get deliveryCostCalc => tr('deliveryCostCalc');
  String get weightKg => tr('weightKg');
  String get trackingHistory => tr('trackingHistory');
  String get noEvents => tr('noEvents');
  String get currentStatus => tr('currentStatus');
  String get parcelDelivered => tr('parcelDelivered');
  String get parcelInProgress => tr('parcelInProgress');
  String get lastUpdate => tr('lastUpdate');
  String get profile => tr('profile');
  String get warehouseAddresses => tr('warehouseAddresses');
  String get changePassword => tr('changePassword');
  String get logout => tr('logout');
  String get language => tr('language');
  String get copied => tr('copied');
  String get refresh => tr('refresh');
  String get cancel => tr('cancel');
  String get retry => tr('retry');

  String parcelsCount(int n) {
    String pattern;
    if (locale.languageCode == 'ru') {
      final mod10 = n % 10;
      final mod100 = n % 100;
      if (mod10 == 1 && mod100 != 11) {
        pattern = tr('parcelsCountOne');
      } else if ([2, 3, 4].contains(mod10) && !(12 <= mod100 && mod100 <= 14)) {
        pattern = tr('parcelsCountFew');
      } else {
        pattern = tr('parcelsCountMany');
      }
    } else {
      pattern = n == 1 ? tr('parcelsCountOne') : tr('parcelsCountMany');
    }
    return pattern.replaceAll('%d', n.toString());
  }
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      ['ru', 'kk', 'en'].contains(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) =>
      SynchronousFuture(AppLocalizations(locale));

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}
