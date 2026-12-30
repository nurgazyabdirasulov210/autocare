# AutoCare — Firebase и панель администратора

## Демонстрационный режим

Обычные точки входа запускают локальную имитацию. Кнопка «Войти через Google» открывает демо-профиль без обращения к Google и без регистрации. Роль можно выбрать на экране входа. Данные сохраняются на устройстве.

```powershell
flutter run --flavor dev
flutter build apk
```

Для настоящего Firebase-входа используйте `-t lib/main_firebase.dart`. На Android предварительно добавьте `enableFirebase=true` в `android/gradle.properties` и установите конфиг нужного флейвора. Остальные шаги ниже относятся к Firebase.

По умолчанию выбран флейвор `dev`. В режиме демонстрации Firebase-конфиг не требуется. Для подключения production Firebase добавьте отдельный конфиг и используйте `flutter build apk --flavor prod -t lib/main_firebase.dart` с включённым `enableFirebase=true`.

## Что подключено

- Firebase Authentication и профили в Firestore.
- Записи, заказ-наряды, сметы и чат синхронизируются через Firestore.
- Cloud Functions проверяют роль, график, специализации и занятость при создании и переносе записи. Занятость резервируется транзакцией.
- Панель администратора доступна пользователю с ролью `admin` в разделе «Админ». В ней можно создавать мастеров, менять графики и специализации, вести прайс и справочник автомобилей, открывать клиентов и статистику. Записи доступны в разделе «Записи», где администратор может переносить их и менять мастера.
- Cloud Functions отправляют FCM-уведомления и выполняют проверки напоминаний. На Android/iOS приложение регистрирует токен после входа, удаляет его при выходе. В открытом приложении уведомление показывается через SnackBar.

## Настройка dev

В проект уже помещён предоставленный Android-конфиг для `autocare-dev-22fc3` и пакета `kg.autocare.autocare.dev`. Публикация правил и функций выполняется владельцем Firebase-проекта. Для Cloud Functions требуется тариф Blaze. Проверьте условия и настройте бюджетные оповещения перед публикацией.

1. В Firebase Console создайте Firestore и включите Authentication → Email/Password, Google и Phone. Для Google добавьте SHA-1 и SHA-256 Android-приложения и обновите `google-services.json` при необходимости. Настройте разрешённые домены для Web.
2. Установите Node.js 22 и Firebase CLI. В корне проекта выполните

```powershell
firebase login --reauth
Set-Location functions
npm ci
npm test
Set-Location ..
firebase deploy --only firestore:rules,firestore:indexes,functions --project autocare-dev-22fc3
```

3. Создайте первый аккаунт администратора в Authentication → Users. В Firestore создайте документ `users/<UID>` с полями `name` и `role` со значением `admin`. Не выдавайте эту роль обычным клиентам. Мастеров создавайте из панели администратора.
4. Запустите Android

```powershell
flutter pub get
flutter run --flavor dev -t lib/main_firebase.dart
```

5. Войдите как администратор. В «Марки и модели» заполните справочник, в «Мастера и графики» создайте мастеров, затем добавьте услуги в редакторе прайса. Укажите категории, длительность и доступных мастеров.

## Веб-панель

Зарегистрируйте Web App в том же Firebase-проекте. Скопируйте `config/firebase.web.example.json` в `config/firebase.web.local.json` и заполните параметрами именно Web App из Firebase Console. Android App ID для Web не подходит. Затем выполните

```powershell
flutter run -d chrome -t lib/main_firebase.dart --dart-define-from-file=config/firebase.web.local.json
flutter build web -t lib/main_firebase.dart --dart-define-from-file=config/firebase.web.local.json
firebase deploy --only hosting --project autocare-dev-22fc3
```

Веб-панель использует тот же интерфейс и вход администратора. FCM в браузере отключён. Для production создайте отдельный Firebase-проект, зарегистрируйте приложения и укажите его ID при публикации. Для Android prod нужен отдельный `android/app/src/prod/google-services.json`, для iOS — соответствующий plist и настройка APNs.

## Проверка и ограничения

```powershell
flutter analyze
flutter test
Set-Location functions
npm test
```

В текущей реализации чат и фотографии находятся в документе заказ-наряда Firestore. Для записи действует ограничение размера полезной нагрузки 850 КБ. Для крупных фото и длинных чатов потребуется перенос в Firebase Storage и отдельные документы сообщений. Сервер проверяет график в часовом поясе Asia/Bishkek, поэтому устройства для записи должны использовать время Кыргызстана.

Для проверки на реальных устройствах необходимы опубликованные функции, правила, включённые провайдеры входа и разрешение уведомлений. После публикации проверьте одновременную запись двух клиентов на один слот, перенос администратором и доставку FCM. Локальные тесты не проверяют доступ к вашему облачному проекту.
