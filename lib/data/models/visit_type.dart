/// What the patient is coming in for. Stored in `appointments.reason`.
enum VisitType {
  firstConsultation('First consultation', 'Assessment and treatment plan'),
  followUp('Follow-up session', 'Continuing your treatment');

  const VisitType(this.label, this.description);

  final String label;
  final String description;
}
