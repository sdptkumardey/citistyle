class Appointment {
  final String id;
  final String appoinment;
  final String client;
  final String name;
  final String mob;
  final String address;
  final String map;
  final String appDate;
  final String appTime;
  final String remarks;
  final String appoinment_service;



  Appointment({
    required this.id,
    required this.appoinment,
    required this.client,
    required this.name,
    required this.mob,
    required this.address,
    required this.map,
    required this.appDate,
    required this.appTime,
    required this.remarks,
    required this.appoinment_service,

  });

  factory Appointment.fromJson(Map<String, dynamic> json) {
    return Appointment(
      id: json['id'],
      appoinment: json['appoinment'],
      client: json['client'],
      name: json['name'],
      mob: json['mob'],
      address: json['address'],
      map: json['map'],
      appDate: json['app_date'],
      appTime: json['app_time'],
      remarks: json['remarks'],
      appoinment_service: json['appoinment_service'],


    );
  }
}
