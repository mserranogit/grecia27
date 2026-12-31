import 'geo_point.dart';

class LabeledLink {
  const LabeledLink({required this.title, required this.url});

  factory LabeledLink.fromJson(Map<String, dynamic> json) {
    return LabeledLink(
      title: json['title'] as String? ?? '',
      url: json['url'] as String? ?? '',
    );
  }

  final String title;
  final String url;
}

class AirportInfo {
  const AirportInfo({
    required this.name,
    required this.code,
    required this.terminal,
    required this.coords,
  });

  factory AirportInfo.fromJson(Map<String, dynamic> json) {
    return AirportInfo(
      name: json['name'] as String? ?? '',
      code: json['code'] as String? ?? '',
      terminal: json['terminal'] as String? ?? '',
      coords: GeoPoint.fromJson(json['coords'] as List<dynamic>),
    );
  }

  final String name;
  final String code;
  final String terminal;
  final GeoPoint coords;
}

class FlightTimes {
  const FlightTimes({
    required this.presentation,
    required this.security,
    required this.boarding,
    required this.disembark,
  });

  factory FlightTimes.fromJson(Map<String, dynamic> json) {
    return FlightTimes(
      presentation: json['presentation'] as String? ?? '',
      security: json['security'] as String? ?? '',
      boarding: json['boarding'] as String? ?? '',
      disembark: json['disembark'] as String? ?? '',
    );
  }

  final String presentation;
  final String security;
  final String boarding;
  final String disembark;
}

class Flight {
  const Flight({
    required this.id,
    required this.dayLabel,
    required this.dayNumber,
    required this.route,
    required this.type,
    required this.airline,
    required this.flightNo,
    required this.departure,
    required this.arrival,
    required this.duration,
    required this.price,
    required this.note,
    required this.origin,
    this.layover,
    required this.dest,
    required this.times,
    required this.links,
  });

  factory Flight.fromJson(Map<String, dynamic> json) {
    final dayText = json['day'] as String? ?? '';
    final airports = (json['airports'] as Map<String, dynamic>?) ?? const {};
    return Flight(
      id: json['id'] as String? ?? '',
      dayLabel: dayText,
      dayNumber: extractDayNumber(dayText),
      route: json['route'] as String? ?? '',
      type: json['type'] as String? ?? '',
      airline: json['airline'] as String? ?? '',
      flightNo: json['flightNo'] as String? ?? '',
      departure: json['departure'] as String? ?? '',
      arrival: json['arrival'] as String? ?? '',
      duration: json['duration'] as String? ?? '',
      price: json['price'] as String? ?? '',
      note: json['note'] as String? ?? '',
      origin: AirportInfo.fromJson(airports['origin'] as Map<String, dynamic>),
      layover: airports['layover'] != null
          ? AirportInfo.fromJson(airports['layover'] as Map<String, dynamic>)
          : null,
      dest: AirportInfo.fromJson(airports['dest'] as Map<String, dynamic>),
      times: FlightTimes.fromJson(
        (json['times'] as Map<String, dynamic>?) ?? const {},
      ),
      links: ((json['links'] as List<dynamic>?) ?? const [])
          .map((e) => LabeledLink.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
    );
  }

  final String id;
  final String dayLabel;
  final int? dayNumber;
  final String route;
  final String type;
  final String airline;
  final String flightNo;
  final String departure;
  final String arrival;
  final String duration;
  final String price;
  final String note;
  final AirportInfo origin;
  final AirportInfo? layover;
  final AirportInfo dest;
  final FlightTimes times;
  final List<LabeledLink> links;
}

class FerryPort {
  const FerryPort({required this.name, required this.coords});

  factory FerryPort.fromJson(Map<String, dynamic> json) {
    return FerryPort(
      name: json['name'] as String? ?? '',
      coords: GeoPoint.fromJson(json['coords'] as List<dynamic>),
    );
  }

  final String name;
  final GeoPoint coords;
}

class Ferry {
  const Ferry({
    required this.id,
    required this.dayLabel,
    required this.dayNumber,
    required this.route,
    required this.operator,
    required this.duration,
    required this.price,
    required this.seniorNote,
    required this.depPort,
    required this.arrPort,
    required this.schedule,
    required this.times,
    required this.link,
  });

  factory Ferry.fromJson(Map<String, dynamic> json) {
    final dayText = json['day'] as String? ?? '';
    final ports = (json['ports'] as Map<String, dynamic>?) ?? const {};
    return Ferry(
      id: json['id'] as String? ?? '',
      dayLabel: dayText,
      dayNumber: extractDayNumber(dayText),
      route: json['route'] as String? ?? '',
      operator: json['operator'] as String? ?? '',
      duration: json['duration'] as String? ?? '',
      price: json['price'] as String? ?? '',
      seniorNote: json['seniorNote'] as String? ?? '',
      depPort: FerryPort.fromJson(ports['dep'] as Map<String, dynamic>),
      arrPort: FerryPort.fromJson(ports['arr'] as Map<String, dynamic>),
      schedule: json['schedule'] as String? ?? '',
      times: json['times'] as String? ?? '',
      link: json['link'] as String? ?? '',
    );
  }

  final String id;
  final String dayLabel;
  final int? dayNumber;
  final String route;
  final String operator;
  final String duration;
  final String price;
  final String seniorNote;
  final FerryPort depPort;
  final FerryPort arrPort;
  final String schedule;
  final String times;
  final String link;
}

class CarPolicy {
  const CarPolicy({
    required this.status,
    required this.details,
    this.ageVerified,
  });

  factory CarPolicy.fromJson(Map<String, dynamic> json) {
    return CarPolicy(
      status: json['status'] as String? ?? '',
      details: json['details'] as String? ?? '',
      ageVerified: json['ageVerified'] as String?,
    );
  }

  final String status;
  final String details;
  final String? ageVerified;
}

class CarRental {
  const CarRental({
    required this.island,
    required this.islandId,
    required this.days,
    required this.carType,
    required this.provider,
    required this.baseCost,
    required this.insuranceCost,
    required this.cost,
    required this.office,
    required this.seniorTerms,
    required this.link,
    this.mapAddress = '',
    this.mapUrl = '',
  });

  factory CarRental.fromJson(Map<String, dynamic> json) {
    final islandName = json['island'] as String? ?? '';
    return CarRental(
      island: islandName,
      islandId: _carIslandToId(islandName),
      days: (json['days'] as num?)?.toInt() ?? 0,
      carType: json['carType'] as String? ?? '',
      provider: json['provider'] as String? ?? '',
      baseCost: json['baseCost'] as String? ?? '',
      insuranceCost: json['insuranceCost'] as String? ?? '',
      cost: json['cost'] as String? ?? '',
      office: json['office'] as String? ?? '',
      seniorTerms: json['seniorTerms'] as String? ?? '',
      link: json['link'] as String? ?? '',
      mapAddress: json['mapAddress'] as String? ?? '',
      mapUrl: json['mapUrl'] as String? ?? '',
    );
  }

  final String island;
  final String islandId;
  final int days;
  final String carType;
  final String provider;
  final String baseCost;
  final String insuranceCost;
  final String cost;
  final String office;
  final String seniorTerms;
  final String link;
  final String mapAddress;
  final String mapUrl;
}

class CarRentalData {
  const CarRentalData({
    required this.seniorPolicy,
    required this.insurancePolicy,
    required this.rentals,
    required this.daysTotal,
    required this.baseTotal,
    required this.insuranceTotal,
    required this.carRentalTotal,
    required this.fuelEstimatedTotal,
    required this.grandTotalMobility,
  });

  factory CarRentalData.fromJson(Map<String, dynamic> json) {
    return CarRentalData(
      seniorPolicy: CarPolicy.fromJson(
        (json['seniorPolicy'] as Map<String, dynamic>?) ?? const {},
      ),
      insurancePolicy: CarPolicy.fromJson(
        (json['insurancePolicy'] as Map<String, dynamic>?) ?? const {},
      ),
      rentals: ((json['rentals'] as List<dynamic>?) ?? const [])
          .map((e) => CarRental.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      daysTotal: (json['carRentalDaysTotal'] as num?)?.toInt() ?? 0,
      baseTotal: json['carRentalBaseTotal'] as String? ?? '',
      insuranceTotal: json['carRentalInsuranceTotal'] as String? ?? '',
      carRentalTotal: json['carRentalTotal'] as String? ?? '',
      fuelEstimatedTotal: json['fuelEstimatedTotal'] as String? ?? '',
      grandTotalMobility: json['grandTotalMobility'] as String? ?? '',
    );
  }

  final CarPolicy seniorPolicy;
  final CarPolicy insurancePolicy;
  final List<CarRental> rentals;
  final int daysTotal;
  final String baseTotal;
  final String insuranceTotal;
  final String carRentalTotal;
  final String fuelEstimatedTotal;
  final String grandTotalMobility;
}

class DayTransports {
  const DayTransports({
    required this.flights,
    required this.ferries,
    this.carRental,
  });

  final List<Flight> flights;
  final List<Ferry> ferries;
  final CarRental? carRental;

  bool get hasAny => flights.isNotEmpty || ferries.isNotEmpty || carRental != null;
}

int? extractDayNumber(String text) {
  final match = RegExp(r'D[íi]a\s*(\d+)', caseSensitive: false).firstMatch(text);
  return match != null ? int.tryParse(match.group(1)!) : null;
}

String _carIslandToId(String name) {
  final n = name.toLowerCase();
  if (n.contains('mykonos')) return 'mykonos';
  if (n.contains('syros')) return 'syros';
  if (n.contains('paros')) return 'paros';
  if (n.contains('naxos')) return 'naxos';
  if (n.contains('milos')) return 'milos';
  return n.trim();
}
