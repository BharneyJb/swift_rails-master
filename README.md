<img src="assets/brand/app-icon/google-play-512.svg" width="96" alt="SwyftRails app icon">

# SwyftRails

A train ticket booking app for Nigeria, built with Flutter, with its own Node.js and MySQL backend. Passengers search for a train, pick a seat, pay through Paystack and get a QR ticket. Staff manage trains, stations, fares and bookings.

![Flutter](https://img.shields.io/badge/Flutter-3.44-blue)
![GetX](https://img.shields.io/badge/State_Management-GetX-purple)
![Node](https://img.shields.io/badge/Backend-Node.js_%2B_MySQL-green)

## Screenshots

Taken in a browser build with sample data.

| Home | Search | Seat selection | Check and pay |
| --- | --- | --- | --- |
| <img src="docs/screenshots/home.png" width="200" alt="Home screen"> | <img src="docs/screenshots/search.png" width="200" alt="Search results"> | <img src="docs/screenshots/seats.png" width="200" alt="Seat map"> | <img src="docs/screenshots/pay.png" width="200" alt="Booking summary"> |

| Ticket | Staff dashboard | Dark home | Dark ticket |
| --- | --- | --- | --- |
| <img src="docs/screenshots/ticket.png" width="200" alt="Paid ticket with QR code"> | <img src="docs/screenshots/staff.png" width="200" alt="Staff dashboard"> | <img src="docs/screenshots/home-dark.png" width="200" alt="Home screen in dark mode"> | <img src="docs/screenshots/ticket-dark.png" width="200" alt="Ticket in dark mode"> |

## Features

**Passengers**
- Register and sign in, with the server's validation errors shown on the matching fields
- Search between stations by date, sorted by earliest or fastest
- Pick a class and seats on a coach map, for up to six passengers
- Pay with Paystack, and retry if a payment fails
- QR tickets, upcoming and past trips, and cancelling an unpaid booking
- In-app notices about bookings, and light and dark themes
- A phone reminder an hour before the train, and trip progress by the timetable
- Password reset with a code sent by email

**Staff**
- Separate sign-in
- Manage trains, stations, coaches, seats, the timetable, fares and bookings
- Scan tickets at the gate, and send refunds for cancelled bookings

## How payments stay correct

- A seat is held for a few minutes while the passenger pays.
- A booking becomes a ticket only after the server has verified the payment with Paystack. The app's own checkout result is never trusted.
- When many people try to book one seat at once, only one gets it.
- A payment that arrives after the seat has gone is marked for refund, which staff send from the app.

## Built with

- **App:** Flutter, GetX, Dio, GetStorage, Paystack Flutter SDK
- **Backend:** [train_ticketing_platform](https://github.com/BharneyJb/train_ticketing_platform): Node.js, Express, MySQL, JWT

```
lib/app/
├── config/     theme
├── core/       API, storage and payment services
├── data/       models
├── modules/    one folder per feature: views, controllers, bindings
├── routes/     navigation
└── widgets/    shared widgets
```

## Run it

You need Flutter 3.44 and a running copy of the backend (see its README).

```bash
git clone https://github.com/BharneyJb/swift_rails-master.git
cd swift_rails-master
flutter pub get
flutter run
```

Before running, set your server's address in `lib/app/core/utils/api_endpoints.dart` (`10.0.2.2` for an Android emulator, your computer's IP for a phone) and your Paystack **test** public key in `lib/app/core/services/payment_service.dart`.

Run the tests with `flutter test`.

## Known limits

- Trip progress comes from the timetable. There is no live train tracking.
- Reminders are set by the phone itself. There are no server push notifications.
- Password reset needs the server's email settings (see its README).
- Payments use Paystack test mode.

## Credits

The backend was built with other contributors; see its commit history.
