import 'appointment.dart';
import 'treatment_plan.dart';
import 'user.dart';

/// Which patients the list shows.
enum PatientFilter { all, activePlan, newPatients }

/// A patient in the doctor's list, with the visits and plan shown next to it.
class PatientDisplay {
  final User patient;
  final Appointment? nextAppointment;

  /// Latest completed visit.
  final Appointment? lastAppointment;
  final TreatmentPlan? activePlan;

  const PatientDisplay({
    required this.patient,
    this.nextAppointment,
    this.lastAppointment,
    this.activePlan,
  });

  /// Patients added in the last [newPatientDays] days count as new.
  static const int newPatientDays = 14;

  bool get isNew =>
      DateTime.now().difference(patient.createdAt).inDays < newPatientDays;
}
