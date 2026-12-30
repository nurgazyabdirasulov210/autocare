setup:
	flutter create . --project-name autocare --org kg.autocare
	rm -f lib/main.dart test/widget_test.dart
	flutter pub add firebase_core firebase_auth cloud_firestore flutter_bloc equatable get_it flutter_screenutil flutter_secure_storage shared_preferences image_picker google_fonts
	flutter pub add dev:flutter_lints
get:
	flutter pub get
gen:
	dart run build_runner build --delete-conflicting-outputs
analyze:
	flutter analyze
test:
	flutter test
run-dev:
	flutter run --flavor dev -t lib/main_dev.dart
run-prod:
	flutter run --flavor prod -t lib/main_prod.dart
apk-prod:
	flutter build apk --release --flavor prod -t lib/main_prod.dart
aab-prod:
	flutter build appbundle --release --flavor prod -t lib/main_prod.dart
clean:
	flutter clean
