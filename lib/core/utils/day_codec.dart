/// The server numbers days 0 = Saturday ... 6 = Friday.
/// Dart's DateTime.weekday is 1 = Monday ... 7 = Sunday, and the whole app
/// uses the Dart numbering. Convert ONLY at the API boundary, with these two.
///
///   Sat  Sun  Mon  Tue  Wed  Thu  Fri
///    0    1    2    3    4    5    6     <- server (dayNumber)
///    6    7    1    2    3    4    5     <- app (DateTime.weekday)
int serverDay(int weekday) => (weekday + 1) % 7;

int weekdayFromServer(int dayNumber) => switch (dayNumber) {
      0 => 6,
      1 => 7,
      _ => (dayNumber - 1).clamp(1, 5).toInt(),
    };
