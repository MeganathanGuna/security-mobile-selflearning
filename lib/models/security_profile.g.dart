// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'security_profile.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class SecurityProfileAdapter extends TypeAdapter<SecurityProfile> {
  @override
  final int typeId = 0;

  @override
  SecurityProfile read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return SecurityProfile(
      faceEmbedding: (fields[0] as List).cast<double>(),
      behaviourMean: (fields[1] as List).cast<double>(),
      behaviourStd: (fields[2] as List).cast<double>(),
      samples: fields[3] as int,
      safeZones: (fields[4] as List?)?.cast<SafeZone>(),
    );
  }

  @override
  void write(BinaryWriter writer, SecurityProfile obj) {
    writer
      ..writeByte(5)
      ..writeByte(0)
      ..write(obj.faceEmbedding)
      ..writeByte(1)
      ..write(obj.behaviourMean)
      ..writeByte(2)
      ..write(obj.behaviourStd)
      ..writeByte(3)
      ..write(obj.samples)
      ..writeByte(4)
      ..write(obj.safeZones);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SecurityProfileAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class SafeZoneAdapter extends TypeAdapter<SafeZone> {
  @override
  final int typeId = 1;

  @override
  SafeZone read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return SafeZone(
      title: fields[0] as String,
      latitude: fields[1] as double,
      longitude: fields[2] as double,
      radiusMeters: fields[3] as double,
    );
  }

  @override
  void write(BinaryWriter writer, SafeZone obj) {
    writer
      ..writeByte(4)
      ..writeByte(0)
      ..write(obj.title)
      ..writeByte(1)
      ..write(obj.latitude)
      ..writeByte(2)
      ..write(obj.longitude)
      ..writeByte(3)
      ..write(obj.radiusMeters);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SafeZoneAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
