.PHONY: run run-web clean reset

# Normal hot-reload run (mobile)
run:
	flutter run

# Admin dashboard
run-web:
	flutter run -d chrome

# Full reset for when objective_c.dylib crashes on iOS 26 simulator
reset:
	flutter clean && flutter pub get && cd ios && pod install --repo-update && cd .. && flutter run

# Clean + pub get without running
clean:
	flutter clean && flutter pub get
