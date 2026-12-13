enum VehicleKind {
  car('Mobil'),
  motor('Motor');

  const VehicleKind(this.label);
  final String label;

  static VehicleKind fromSeatCapacity(int capacity) =>
      capacity <= 1 ? motor : car;
}
