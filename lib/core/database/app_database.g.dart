// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $DeliveryBatchesTable extends DeliveryBatches
    with TableInfo<$DeliveryBatchesTable, DeliveryBatchRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DeliveryBatchesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, String> deliveryDate =
      GeneratedColumn<String>(
        'delivery_date',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($DeliveryBatchesTable.$converterdeliveryDate);
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, deliveryDate, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'delivery_batches';
  @override
  VerificationContext validateIntegrity(
    Insertable<DeliveryBatchRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DeliveryBatchRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DeliveryBatchRow(
      id:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}id'],
          )!,
      name:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}name'],
          )!,
      deliveryDate: $DeliveryBatchesTable.$converterdeliveryDate.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}delivery_date'],
        )!,
      ),
      createdAt:
          attachedDatabase.typeMapping.read(
            DriftSqlType.dateTime,
            data['${effectivePrefix}created_at'],
          )!,
    );
  }

  @override
  $DeliveryBatchesTable createAlias(String alias) {
    return $DeliveryBatchesTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, String> $converterdeliveryDate =
      const CalendarDayConverter();
}

class DeliveryBatchRow extends DataClass
    implements Insertable<DeliveryBatchRow> {
  final String id;
  final String name;

  /// Calendar day, 'yyyy-MM-dd' (see [CalendarDayConverter]).
  final DateTime deliveryDate;
  final DateTime createdAt;
  const DeliveryBatchRow({
    required this.id,
    required this.name,
    required this.deliveryDate,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    {
      map['delivery_date'] = Variable<String>(
        $DeliveryBatchesTable.$converterdeliveryDate.toSql(deliveryDate),
      );
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  DeliveryBatchesCompanion toCompanion(bool nullToAbsent) {
    return DeliveryBatchesCompanion(
      id: Value(id),
      name: Value(name),
      deliveryDate: Value(deliveryDate),
      createdAt: Value(createdAt),
    );
  }

  factory DeliveryBatchRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DeliveryBatchRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      deliveryDate: serializer.fromJson<DateTime>(json['deliveryDate']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'deliveryDate': serializer.toJson<DateTime>(deliveryDate),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  DeliveryBatchRow copyWith({
    String? id,
    String? name,
    DateTime? deliveryDate,
    DateTime? createdAt,
  }) => DeliveryBatchRow(
    id: id ?? this.id,
    name: name ?? this.name,
    deliveryDate: deliveryDate ?? this.deliveryDate,
    createdAt: createdAt ?? this.createdAt,
  );
  DeliveryBatchRow copyWithCompanion(DeliveryBatchesCompanion data) {
    return DeliveryBatchRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      deliveryDate:
          data.deliveryDate.present
              ? data.deliveryDate.value
              : this.deliveryDate,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DeliveryBatchRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('deliveryDate: $deliveryDate, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, deliveryDate, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DeliveryBatchRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.deliveryDate == this.deliveryDate &&
          other.createdAt == this.createdAt);
}

class DeliveryBatchesCompanion extends UpdateCompanion<DeliveryBatchRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<DateTime> deliveryDate;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const DeliveryBatchesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.deliveryDate = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DeliveryBatchesCompanion.insert({
    required String id,
    required String name,
    required DateTime deliveryDate,
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       deliveryDate = Value(deliveryDate),
       createdAt = Value(createdAt);
  static Insertable<DeliveryBatchRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? deliveryDate,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (deliveryDate != null) 'delivery_date': deliveryDate,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DeliveryBatchesCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<DateTime>? deliveryDate,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return DeliveryBatchesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      deliveryDate: deliveryDate ?? this.deliveryDate,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (deliveryDate.present) {
      map['delivery_date'] = Variable<String>(
        $DeliveryBatchesTable.$converterdeliveryDate.toSql(deliveryDate.value),
      );
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DeliveryBatchesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('deliveryDate: $deliveryDate, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BuildingsTable extends Buildings
    with TableInfo<$BuildingsTable, BuildingRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BuildingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _streetMeta = const VerificationMeta('street');
  @override
  late final GeneratedColumn<String> street = GeneratedColumn<String>(
    'street',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _buildingNumberMeta = const VerificationMeta(
    'buildingNumber',
  );
  @override
  late final GeneratedColumn<String> buildingNumber = GeneratedColumn<String>(
    'building_number',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _postalCodeMeta = const VerificationMeta(
    'postalCode',
  );
  @override
  late final GeneratedColumn<String> postalCode = GeneratedColumn<String>(
    'postal_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cityMeta = const VerificationMeta('city');
  @override
  late final GeneratedColumn<String> city = GeneratedColumn<String>(
    'city',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entranceMeta = const VerificationMeta(
    'entrance',
  );
  @override
  late final GeneratedColumn<String> entrance = GeneratedColumn<String>(
    'entrance',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _normalizedKeyMeta = const VerificationMeta(
    'normalizedKey',
  );
  @override
  late final GeneratedColumn<String> normalizedKey = GeneratedColumn<String>(
    'normalized_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    street,
    buildingNumber,
    postalCode,
    city,
    entrance,
    normalizedKey,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'buildings';
  @override
  VerificationContext validateIntegrity(
    Insertable<BuildingRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('street')) {
      context.handle(
        _streetMeta,
        street.isAcceptableOrUnknown(data['street']!, _streetMeta),
      );
    } else if (isInserting) {
      context.missing(_streetMeta);
    }
    if (data.containsKey('building_number')) {
      context.handle(
        _buildingNumberMeta,
        buildingNumber.isAcceptableOrUnknown(
          data['building_number']!,
          _buildingNumberMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_buildingNumberMeta);
    }
    if (data.containsKey('postal_code')) {
      context.handle(
        _postalCodeMeta,
        postalCode.isAcceptableOrUnknown(data['postal_code']!, _postalCodeMeta),
      );
    } else if (isInserting) {
      context.missing(_postalCodeMeta);
    }
    if (data.containsKey('city')) {
      context.handle(
        _cityMeta,
        city.isAcceptableOrUnknown(data['city']!, _cityMeta),
      );
    } else if (isInserting) {
      context.missing(_cityMeta);
    }
    if (data.containsKey('entrance')) {
      context.handle(
        _entranceMeta,
        entrance.isAcceptableOrUnknown(data['entrance']!, _entranceMeta),
      );
    }
    if (data.containsKey('normalized_key')) {
      context.handle(
        _normalizedKeyMeta,
        normalizedKey.isAcceptableOrUnknown(
          data['normalized_key']!,
          _normalizedKeyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_normalizedKeyMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BuildingRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BuildingRow(
      id:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}id'],
          )!,
      street:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}street'],
          )!,
      buildingNumber:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}building_number'],
          )!,
      postalCode:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}postal_code'],
          )!,
      city:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}city'],
          )!,
      entrance: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entrance'],
      ),
      normalizedKey:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}normalized_key'],
          )!,
    );
  }

  @override
  $BuildingsTable createAlias(String alias) {
    return $BuildingsTable(attachedDatabase, alias);
  }
}

class BuildingRow extends DataClass implements Insertable<BuildingRow> {
  final String id;
  final String street;
  final String buildingNumber;
  final String postalCode;
  final String city;
  final String? entrance;
  final String normalizedKey;
  const BuildingRow({
    required this.id,
    required this.street,
    required this.buildingNumber,
    required this.postalCode,
    required this.city,
    this.entrance,
    required this.normalizedKey,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['street'] = Variable<String>(street);
    map['building_number'] = Variable<String>(buildingNumber);
    map['postal_code'] = Variable<String>(postalCode);
    map['city'] = Variable<String>(city);
    if (!nullToAbsent || entrance != null) {
      map['entrance'] = Variable<String>(entrance);
    }
    map['normalized_key'] = Variable<String>(normalizedKey);
    return map;
  }

  BuildingsCompanion toCompanion(bool nullToAbsent) {
    return BuildingsCompanion(
      id: Value(id),
      street: Value(street),
      buildingNumber: Value(buildingNumber),
      postalCode: Value(postalCode),
      city: Value(city),
      entrance:
          entrance == null && nullToAbsent
              ? const Value.absent()
              : Value(entrance),
      normalizedKey: Value(normalizedKey),
    );
  }

  factory BuildingRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BuildingRow(
      id: serializer.fromJson<String>(json['id']),
      street: serializer.fromJson<String>(json['street']),
      buildingNumber: serializer.fromJson<String>(json['buildingNumber']),
      postalCode: serializer.fromJson<String>(json['postalCode']),
      city: serializer.fromJson<String>(json['city']),
      entrance: serializer.fromJson<String?>(json['entrance']),
      normalizedKey: serializer.fromJson<String>(json['normalizedKey']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'street': serializer.toJson<String>(street),
      'buildingNumber': serializer.toJson<String>(buildingNumber),
      'postalCode': serializer.toJson<String>(postalCode),
      'city': serializer.toJson<String>(city),
      'entrance': serializer.toJson<String?>(entrance),
      'normalizedKey': serializer.toJson<String>(normalizedKey),
    };
  }

  BuildingRow copyWith({
    String? id,
    String? street,
    String? buildingNumber,
    String? postalCode,
    String? city,
    Value<String?> entrance = const Value.absent(),
    String? normalizedKey,
  }) => BuildingRow(
    id: id ?? this.id,
    street: street ?? this.street,
    buildingNumber: buildingNumber ?? this.buildingNumber,
    postalCode: postalCode ?? this.postalCode,
    city: city ?? this.city,
    entrance: entrance.present ? entrance.value : this.entrance,
    normalizedKey: normalizedKey ?? this.normalizedKey,
  );
  BuildingRow copyWithCompanion(BuildingsCompanion data) {
    return BuildingRow(
      id: data.id.present ? data.id.value : this.id,
      street: data.street.present ? data.street.value : this.street,
      buildingNumber:
          data.buildingNumber.present
              ? data.buildingNumber.value
              : this.buildingNumber,
      postalCode:
          data.postalCode.present ? data.postalCode.value : this.postalCode,
      city: data.city.present ? data.city.value : this.city,
      entrance: data.entrance.present ? data.entrance.value : this.entrance,
      normalizedKey:
          data.normalizedKey.present
              ? data.normalizedKey.value
              : this.normalizedKey,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BuildingRow(')
          ..write('id: $id, ')
          ..write('street: $street, ')
          ..write('buildingNumber: $buildingNumber, ')
          ..write('postalCode: $postalCode, ')
          ..write('city: $city, ')
          ..write('entrance: $entrance, ')
          ..write('normalizedKey: $normalizedKey')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    street,
    buildingNumber,
    postalCode,
    city,
    entrance,
    normalizedKey,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BuildingRow &&
          other.id == this.id &&
          other.street == this.street &&
          other.buildingNumber == this.buildingNumber &&
          other.postalCode == this.postalCode &&
          other.city == this.city &&
          other.entrance == this.entrance &&
          other.normalizedKey == this.normalizedKey);
}

class BuildingsCompanion extends UpdateCompanion<BuildingRow> {
  final Value<String> id;
  final Value<String> street;
  final Value<String> buildingNumber;
  final Value<String> postalCode;
  final Value<String> city;
  final Value<String?> entrance;
  final Value<String> normalizedKey;
  final Value<int> rowid;
  const BuildingsCompanion({
    this.id = const Value.absent(),
    this.street = const Value.absent(),
    this.buildingNumber = const Value.absent(),
    this.postalCode = const Value.absent(),
    this.city = const Value.absent(),
    this.entrance = const Value.absent(),
    this.normalizedKey = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BuildingsCompanion.insert({
    required String id,
    required String street,
    required String buildingNumber,
    required String postalCode,
    required String city,
    this.entrance = const Value.absent(),
    required String normalizedKey,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       street = Value(street),
       buildingNumber = Value(buildingNumber),
       postalCode = Value(postalCode),
       city = Value(city),
       normalizedKey = Value(normalizedKey);
  static Insertable<BuildingRow> custom({
    Expression<String>? id,
    Expression<String>? street,
    Expression<String>? buildingNumber,
    Expression<String>? postalCode,
    Expression<String>? city,
    Expression<String>? entrance,
    Expression<String>? normalizedKey,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (street != null) 'street': street,
      if (buildingNumber != null) 'building_number': buildingNumber,
      if (postalCode != null) 'postal_code': postalCode,
      if (city != null) 'city': city,
      if (entrance != null) 'entrance': entrance,
      if (normalizedKey != null) 'normalized_key': normalizedKey,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BuildingsCompanion copyWith({
    Value<String>? id,
    Value<String>? street,
    Value<String>? buildingNumber,
    Value<String>? postalCode,
    Value<String>? city,
    Value<String?>? entrance,
    Value<String>? normalizedKey,
    Value<int>? rowid,
  }) {
    return BuildingsCompanion(
      id: id ?? this.id,
      street: street ?? this.street,
      buildingNumber: buildingNumber ?? this.buildingNumber,
      postalCode: postalCode ?? this.postalCode,
      city: city ?? this.city,
      entrance: entrance ?? this.entrance,
      normalizedKey: normalizedKey ?? this.normalizedKey,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (street.present) {
      map['street'] = Variable<String>(street.value);
    }
    if (buildingNumber.present) {
      map['building_number'] = Variable<String>(buildingNumber.value);
    }
    if (postalCode.present) {
      map['postal_code'] = Variable<String>(postalCode.value);
    }
    if (city.present) {
      map['city'] = Variable<String>(city.value);
    }
    if (entrance.present) {
      map['entrance'] = Variable<String>(entrance.value);
    }
    if (normalizedKey.present) {
      map['normalized_key'] = Variable<String>(normalizedKey.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BuildingsCompanion(')
          ..write('id: $id, ')
          ..write('street: $street, ')
          ..write('buildingNumber: $buildingNumber, ')
          ..write('postalCode: $postalCode, ')
          ..write('city: $city, ')
          ..write('entrance: $entrance, ')
          ..write('normalizedKey: $normalizedKey, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ParcelsTable extends Parcels with TableInfo<$ParcelsTable, ParcelRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ParcelsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _trackingNumberMeta = const VerificationMeta(
    'trackingNumber',
  );
  @override
  late final GeneratedColumn<String> trackingNumber = GeneratedColumn<String>(
    'tracking_number',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'UNIQUE COLLATE NOCASE',
  );
  static const VerificationMeta _barcodeFormatMeta = const VerificationMeta(
    'barcodeFormat',
  );
  @override
  late final GeneratedColumn<String> barcodeFormat = GeneratedColumn<String>(
    'barcode_format',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _recipientNameMeta = const VerificationMeta(
    'recipientName',
  );
  @override
  late final GeneratedColumn<String> recipientName = GeneratedColumn<String>(
    'recipient_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _streetMeta = const VerificationMeta('street');
  @override
  late final GeneratedColumn<String> street = GeneratedColumn<String>(
    'street',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _buildingNumberMeta = const VerificationMeta(
    'buildingNumber',
  );
  @override
  late final GeneratedColumn<String> buildingNumber = GeneratedColumn<String>(
    'building_number',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _postalCodeMeta = const VerificationMeta(
    'postalCode',
  );
  @override
  late final GeneratedColumn<String> postalCode = GeneratedColumn<String>(
    'postal_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cityMeta = const VerificationMeta('city');
  @override
  late final GeneratedColumn<String> city = GeneratedColumn<String>(
    'city',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _floorMeta = const VerificationMeta('floor');
  @override
  late final GeneratedColumn<String> floor = GeneratedColumn<String>(
    'floor',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _apartmentMeta = const VerificationMeta(
    'apartment',
  );
  @override
  late final GeneratedColumn<String> apartment = GeneratedColumn<String>(
    'apartment',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _entranceMeta = const VerificationMeta(
    'entrance',
  );
  @override
  late final GeneratedColumn<String> entrance = GeneratedColumn<String>(
    'entrance',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _neighbourhoodMeta = const VerificationMeta(
    'neighbourhood',
  );
  @override
  late final GeneratedColumn<String> neighbourhood = GeneratedColumn<String>(
    'neighbourhood',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<ParcelStatus, String> status =
      GeneratedColumn<String>(
        'status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<ParcelStatus>($ParcelsTable.$converterstatus);
  static const VerificationMeta _scannedAtMeta = const VerificationMeta(
    'scannedAt',
  );
  @override
  late final GeneratedColumn<DateTime> scannedAt = GeneratedColumn<DateTime>(
    'scanned_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _requiresReviewMeta = const VerificationMeta(
    'requiresReview',
  );
  @override
  late final GeneratedColumn<bool> requiresReview = GeneratedColumn<bool>(
    'requires_review',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("requires_review" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _batchIdMeta = const VerificationMeta(
    'batchId',
  );
  @override
  late final GeneratedColumn<String> batchId = GeneratedColumn<String>(
    'batch_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES delivery_batches (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _buildingIdMeta = const VerificationMeta(
    'buildingId',
  );
  @override
  late final GeneratedColumn<String> buildingId = GeneratedColumn<String>(
    'building_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES buildings (id) ON DELETE SET NULL',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    trackingNumber,
    barcodeFormat,
    recipientName,
    street,
    buildingNumber,
    postalCode,
    city,
    floor,
    apartment,
    entrance,
    neighbourhood,
    status,
    scannedAt,
    requiresReview,
    batchId,
    buildingId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'parcels';
  @override
  VerificationContext validateIntegrity(
    Insertable<ParcelRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('tracking_number')) {
      context.handle(
        _trackingNumberMeta,
        trackingNumber.isAcceptableOrUnknown(
          data['tracking_number']!,
          _trackingNumberMeta,
        ),
      );
    }
    if (data.containsKey('barcode_format')) {
      context.handle(
        _barcodeFormatMeta,
        barcodeFormat.isAcceptableOrUnknown(
          data['barcode_format']!,
          _barcodeFormatMeta,
        ),
      );
    }
    if (data.containsKey('recipient_name')) {
      context.handle(
        _recipientNameMeta,
        recipientName.isAcceptableOrUnknown(
          data['recipient_name']!,
          _recipientNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_recipientNameMeta);
    }
    if (data.containsKey('street')) {
      context.handle(
        _streetMeta,
        street.isAcceptableOrUnknown(data['street']!, _streetMeta),
      );
    } else if (isInserting) {
      context.missing(_streetMeta);
    }
    if (data.containsKey('building_number')) {
      context.handle(
        _buildingNumberMeta,
        buildingNumber.isAcceptableOrUnknown(
          data['building_number']!,
          _buildingNumberMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_buildingNumberMeta);
    }
    if (data.containsKey('postal_code')) {
      context.handle(
        _postalCodeMeta,
        postalCode.isAcceptableOrUnknown(data['postal_code']!, _postalCodeMeta),
      );
    } else if (isInserting) {
      context.missing(_postalCodeMeta);
    }
    if (data.containsKey('city')) {
      context.handle(
        _cityMeta,
        city.isAcceptableOrUnknown(data['city']!, _cityMeta),
      );
    } else if (isInserting) {
      context.missing(_cityMeta);
    }
    if (data.containsKey('floor')) {
      context.handle(
        _floorMeta,
        floor.isAcceptableOrUnknown(data['floor']!, _floorMeta),
      );
    }
    if (data.containsKey('apartment')) {
      context.handle(
        _apartmentMeta,
        apartment.isAcceptableOrUnknown(data['apartment']!, _apartmentMeta),
      );
    }
    if (data.containsKey('entrance')) {
      context.handle(
        _entranceMeta,
        entrance.isAcceptableOrUnknown(data['entrance']!, _entranceMeta),
      );
    }
    if (data.containsKey('neighbourhood')) {
      context.handle(
        _neighbourhoodMeta,
        neighbourhood.isAcceptableOrUnknown(
          data['neighbourhood']!,
          _neighbourhoodMeta,
        ),
      );
    }
    if (data.containsKey('scanned_at')) {
      context.handle(
        _scannedAtMeta,
        scannedAt.isAcceptableOrUnknown(data['scanned_at']!, _scannedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_scannedAtMeta);
    }
    if (data.containsKey('requires_review')) {
      context.handle(
        _requiresReviewMeta,
        requiresReview.isAcceptableOrUnknown(
          data['requires_review']!,
          _requiresReviewMeta,
        ),
      );
    }
    if (data.containsKey('batch_id')) {
      context.handle(
        _batchIdMeta,
        batchId.isAcceptableOrUnknown(data['batch_id']!, _batchIdMeta),
      );
    } else if (isInserting) {
      context.missing(_batchIdMeta);
    }
    if (data.containsKey('building_id')) {
      context.handle(
        _buildingIdMeta,
        buildingId.isAcceptableOrUnknown(data['building_id']!, _buildingIdMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ParcelRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ParcelRow(
      id:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}id'],
          )!,
      trackingNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tracking_number'],
      ),
      barcodeFormat: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}barcode_format'],
      ),
      recipientName:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}recipient_name'],
          )!,
      street:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}street'],
          )!,
      buildingNumber:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}building_number'],
          )!,
      postalCode:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}postal_code'],
          )!,
      city:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}city'],
          )!,
      floor: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}floor'],
      ),
      apartment: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}apartment'],
      ),
      entrance: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entrance'],
      ),
      neighbourhood: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}neighbourhood'],
      ),
      status: $ParcelsTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}status'],
        )!,
      ),
      scannedAt:
          attachedDatabase.typeMapping.read(
            DriftSqlType.dateTime,
            data['${effectivePrefix}scanned_at'],
          )!,
      requiresReview:
          attachedDatabase.typeMapping.read(
            DriftSqlType.bool,
            data['${effectivePrefix}requires_review'],
          )!,
      batchId:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}batch_id'],
          )!,
      buildingId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}building_id'],
      ),
    );
  }

  @override
  $ParcelsTable createAlias(String alias) {
    return $ParcelsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<ParcelStatus, String, String> $converterstatus =
      const EnumNameConverter<ParcelStatus>(ParcelStatus.values);
}

class ParcelRow extends DataClass implements Insertable<ParcelRow> {
  final String id;

  /// Case-insensitive: 'pt123' and 'PT123' are the same parcel, both for
  /// the UNIQUE constraint and for `=` comparisons on this column.
  final String? trackingNumber;
  final String? barcodeFormat;
  final String recipientName;
  final String street;
  final String buildingNumber;
  final String postalCode;
  final String city;
  final String? floor;
  final String? apartment;
  final String? entrance;
  final String? neighbourhood;
  final ParcelStatus status;
  final DateTime scannedAt;
  final bool requiresReview;
  final String batchId;
  final String? buildingId;
  const ParcelRow({
    required this.id,
    this.trackingNumber,
    this.barcodeFormat,
    required this.recipientName,
    required this.street,
    required this.buildingNumber,
    required this.postalCode,
    required this.city,
    this.floor,
    this.apartment,
    this.entrance,
    this.neighbourhood,
    required this.status,
    required this.scannedAt,
    required this.requiresReview,
    required this.batchId,
    this.buildingId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || trackingNumber != null) {
      map['tracking_number'] = Variable<String>(trackingNumber);
    }
    if (!nullToAbsent || barcodeFormat != null) {
      map['barcode_format'] = Variable<String>(barcodeFormat);
    }
    map['recipient_name'] = Variable<String>(recipientName);
    map['street'] = Variable<String>(street);
    map['building_number'] = Variable<String>(buildingNumber);
    map['postal_code'] = Variable<String>(postalCode);
    map['city'] = Variable<String>(city);
    if (!nullToAbsent || floor != null) {
      map['floor'] = Variable<String>(floor);
    }
    if (!nullToAbsent || apartment != null) {
      map['apartment'] = Variable<String>(apartment);
    }
    if (!nullToAbsent || entrance != null) {
      map['entrance'] = Variable<String>(entrance);
    }
    if (!nullToAbsent || neighbourhood != null) {
      map['neighbourhood'] = Variable<String>(neighbourhood);
    }
    {
      map['status'] = Variable<String>(
        $ParcelsTable.$converterstatus.toSql(status),
      );
    }
    map['scanned_at'] = Variable<DateTime>(scannedAt);
    map['requires_review'] = Variable<bool>(requiresReview);
    map['batch_id'] = Variable<String>(batchId);
    if (!nullToAbsent || buildingId != null) {
      map['building_id'] = Variable<String>(buildingId);
    }
    return map;
  }

  ParcelsCompanion toCompanion(bool nullToAbsent) {
    return ParcelsCompanion(
      id: Value(id),
      trackingNumber:
          trackingNumber == null && nullToAbsent
              ? const Value.absent()
              : Value(trackingNumber),
      barcodeFormat:
          barcodeFormat == null && nullToAbsent
              ? const Value.absent()
              : Value(barcodeFormat),
      recipientName: Value(recipientName),
      street: Value(street),
      buildingNumber: Value(buildingNumber),
      postalCode: Value(postalCode),
      city: Value(city),
      floor:
          floor == null && nullToAbsent ? const Value.absent() : Value(floor),
      apartment:
          apartment == null && nullToAbsent
              ? const Value.absent()
              : Value(apartment),
      entrance:
          entrance == null && nullToAbsent
              ? const Value.absent()
              : Value(entrance),
      neighbourhood:
          neighbourhood == null && nullToAbsent
              ? const Value.absent()
              : Value(neighbourhood),
      status: Value(status),
      scannedAt: Value(scannedAt),
      requiresReview: Value(requiresReview),
      batchId: Value(batchId),
      buildingId:
          buildingId == null && nullToAbsent
              ? const Value.absent()
              : Value(buildingId),
    );
  }

  factory ParcelRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ParcelRow(
      id: serializer.fromJson<String>(json['id']),
      trackingNumber: serializer.fromJson<String?>(json['trackingNumber']),
      barcodeFormat: serializer.fromJson<String?>(json['barcodeFormat']),
      recipientName: serializer.fromJson<String>(json['recipientName']),
      street: serializer.fromJson<String>(json['street']),
      buildingNumber: serializer.fromJson<String>(json['buildingNumber']),
      postalCode: serializer.fromJson<String>(json['postalCode']),
      city: serializer.fromJson<String>(json['city']),
      floor: serializer.fromJson<String?>(json['floor']),
      apartment: serializer.fromJson<String?>(json['apartment']),
      entrance: serializer.fromJson<String?>(json['entrance']),
      neighbourhood: serializer.fromJson<String?>(json['neighbourhood']),
      status: $ParcelsTable.$converterstatus.fromJson(
        serializer.fromJson<String>(json['status']),
      ),
      scannedAt: serializer.fromJson<DateTime>(json['scannedAt']),
      requiresReview: serializer.fromJson<bool>(json['requiresReview']),
      batchId: serializer.fromJson<String>(json['batchId']),
      buildingId: serializer.fromJson<String?>(json['buildingId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'trackingNumber': serializer.toJson<String?>(trackingNumber),
      'barcodeFormat': serializer.toJson<String?>(barcodeFormat),
      'recipientName': serializer.toJson<String>(recipientName),
      'street': serializer.toJson<String>(street),
      'buildingNumber': serializer.toJson<String>(buildingNumber),
      'postalCode': serializer.toJson<String>(postalCode),
      'city': serializer.toJson<String>(city),
      'floor': serializer.toJson<String?>(floor),
      'apartment': serializer.toJson<String?>(apartment),
      'entrance': serializer.toJson<String?>(entrance),
      'neighbourhood': serializer.toJson<String?>(neighbourhood),
      'status': serializer.toJson<String>(
        $ParcelsTable.$converterstatus.toJson(status),
      ),
      'scannedAt': serializer.toJson<DateTime>(scannedAt),
      'requiresReview': serializer.toJson<bool>(requiresReview),
      'batchId': serializer.toJson<String>(batchId),
      'buildingId': serializer.toJson<String?>(buildingId),
    };
  }

  ParcelRow copyWith({
    String? id,
    Value<String?> trackingNumber = const Value.absent(),
    Value<String?> barcodeFormat = const Value.absent(),
    String? recipientName,
    String? street,
    String? buildingNumber,
    String? postalCode,
    String? city,
    Value<String?> floor = const Value.absent(),
    Value<String?> apartment = const Value.absent(),
    Value<String?> entrance = const Value.absent(),
    Value<String?> neighbourhood = const Value.absent(),
    ParcelStatus? status,
    DateTime? scannedAt,
    bool? requiresReview,
    String? batchId,
    Value<String?> buildingId = const Value.absent(),
  }) => ParcelRow(
    id: id ?? this.id,
    trackingNumber:
        trackingNumber.present ? trackingNumber.value : this.trackingNumber,
    barcodeFormat:
        barcodeFormat.present ? barcodeFormat.value : this.barcodeFormat,
    recipientName: recipientName ?? this.recipientName,
    street: street ?? this.street,
    buildingNumber: buildingNumber ?? this.buildingNumber,
    postalCode: postalCode ?? this.postalCode,
    city: city ?? this.city,
    floor: floor.present ? floor.value : this.floor,
    apartment: apartment.present ? apartment.value : this.apartment,
    entrance: entrance.present ? entrance.value : this.entrance,
    neighbourhood:
        neighbourhood.present ? neighbourhood.value : this.neighbourhood,
    status: status ?? this.status,
    scannedAt: scannedAt ?? this.scannedAt,
    requiresReview: requiresReview ?? this.requiresReview,
    batchId: batchId ?? this.batchId,
    buildingId: buildingId.present ? buildingId.value : this.buildingId,
  );
  ParcelRow copyWithCompanion(ParcelsCompanion data) {
    return ParcelRow(
      id: data.id.present ? data.id.value : this.id,
      trackingNumber:
          data.trackingNumber.present
              ? data.trackingNumber.value
              : this.trackingNumber,
      barcodeFormat:
          data.barcodeFormat.present
              ? data.barcodeFormat.value
              : this.barcodeFormat,
      recipientName:
          data.recipientName.present
              ? data.recipientName.value
              : this.recipientName,
      street: data.street.present ? data.street.value : this.street,
      buildingNumber:
          data.buildingNumber.present
              ? data.buildingNumber.value
              : this.buildingNumber,
      postalCode:
          data.postalCode.present ? data.postalCode.value : this.postalCode,
      city: data.city.present ? data.city.value : this.city,
      floor: data.floor.present ? data.floor.value : this.floor,
      apartment: data.apartment.present ? data.apartment.value : this.apartment,
      entrance: data.entrance.present ? data.entrance.value : this.entrance,
      neighbourhood:
          data.neighbourhood.present
              ? data.neighbourhood.value
              : this.neighbourhood,
      status: data.status.present ? data.status.value : this.status,
      scannedAt: data.scannedAt.present ? data.scannedAt.value : this.scannedAt,
      requiresReview:
          data.requiresReview.present
              ? data.requiresReview.value
              : this.requiresReview,
      batchId: data.batchId.present ? data.batchId.value : this.batchId,
      buildingId:
          data.buildingId.present ? data.buildingId.value : this.buildingId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ParcelRow(')
          ..write('id: $id, ')
          ..write('trackingNumber: $trackingNumber, ')
          ..write('barcodeFormat: $barcodeFormat, ')
          ..write('recipientName: $recipientName, ')
          ..write('street: $street, ')
          ..write('buildingNumber: $buildingNumber, ')
          ..write('postalCode: $postalCode, ')
          ..write('city: $city, ')
          ..write('floor: $floor, ')
          ..write('apartment: $apartment, ')
          ..write('entrance: $entrance, ')
          ..write('neighbourhood: $neighbourhood, ')
          ..write('status: $status, ')
          ..write('scannedAt: $scannedAt, ')
          ..write('requiresReview: $requiresReview, ')
          ..write('batchId: $batchId, ')
          ..write('buildingId: $buildingId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    trackingNumber,
    barcodeFormat,
    recipientName,
    street,
    buildingNumber,
    postalCode,
    city,
    floor,
    apartment,
    entrance,
    neighbourhood,
    status,
    scannedAt,
    requiresReview,
    batchId,
    buildingId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ParcelRow &&
          other.id == this.id &&
          other.trackingNumber == this.trackingNumber &&
          other.barcodeFormat == this.barcodeFormat &&
          other.recipientName == this.recipientName &&
          other.street == this.street &&
          other.buildingNumber == this.buildingNumber &&
          other.postalCode == this.postalCode &&
          other.city == this.city &&
          other.floor == this.floor &&
          other.apartment == this.apartment &&
          other.entrance == this.entrance &&
          other.neighbourhood == this.neighbourhood &&
          other.status == this.status &&
          other.scannedAt == this.scannedAt &&
          other.requiresReview == this.requiresReview &&
          other.batchId == this.batchId &&
          other.buildingId == this.buildingId);
}

class ParcelsCompanion extends UpdateCompanion<ParcelRow> {
  final Value<String> id;
  final Value<String?> trackingNumber;
  final Value<String?> barcodeFormat;
  final Value<String> recipientName;
  final Value<String> street;
  final Value<String> buildingNumber;
  final Value<String> postalCode;
  final Value<String> city;
  final Value<String?> floor;
  final Value<String?> apartment;
  final Value<String?> entrance;
  final Value<String?> neighbourhood;
  final Value<ParcelStatus> status;
  final Value<DateTime> scannedAt;
  final Value<bool> requiresReview;
  final Value<String> batchId;
  final Value<String?> buildingId;
  final Value<int> rowid;
  const ParcelsCompanion({
    this.id = const Value.absent(),
    this.trackingNumber = const Value.absent(),
    this.barcodeFormat = const Value.absent(),
    this.recipientName = const Value.absent(),
    this.street = const Value.absent(),
    this.buildingNumber = const Value.absent(),
    this.postalCode = const Value.absent(),
    this.city = const Value.absent(),
    this.floor = const Value.absent(),
    this.apartment = const Value.absent(),
    this.entrance = const Value.absent(),
    this.neighbourhood = const Value.absent(),
    this.status = const Value.absent(),
    this.scannedAt = const Value.absent(),
    this.requiresReview = const Value.absent(),
    this.batchId = const Value.absent(),
    this.buildingId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ParcelsCompanion.insert({
    required String id,
    this.trackingNumber = const Value.absent(),
    this.barcodeFormat = const Value.absent(),
    required String recipientName,
    required String street,
    required String buildingNumber,
    required String postalCode,
    required String city,
    this.floor = const Value.absent(),
    this.apartment = const Value.absent(),
    this.entrance = const Value.absent(),
    this.neighbourhood = const Value.absent(),
    required ParcelStatus status,
    required DateTime scannedAt,
    this.requiresReview = const Value.absent(),
    required String batchId,
    this.buildingId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       recipientName = Value(recipientName),
       street = Value(street),
       buildingNumber = Value(buildingNumber),
       postalCode = Value(postalCode),
       city = Value(city),
       status = Value(status),
       scannedAt = Value(scannedAt),
       batchId = Value(batchId);
  static Insertable<ParcelRow> custom({
    Expression<String>? id,
    Expression<String>? trackingNumber,
    Expression<String>? barcodeFormat,
    Expression<String>? recipientName,
    Expression<String>? street,
    Expression<String>? buildingNumber,
    Expression<String>? postalCode,
    Expression<String>? city,
    Expression<String>? floor,
    Expression<String>? apartment,
    Expression<String>? entrance,
    Expression<String>? neighbourhood,
    Expression<String>? status,
    Expression<DateTime>? scannedAt,
    Expression<bool>? requiresReview,
    Expression<String>? batchId,
    Expression<String>? buildingId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (trackingNumber != null) 'tracking_number': trackingNumber,
      if (barcodeFormat != null) 'barcode_format': barcodeFormat,
      if (recipientName != null) 'recipient_name': recipientName,
      if (street != null) 'street': street,
      if (buildingNumber != null) 'building_number': buildingNumber,
      if (postalCode != null) 'postal_code': postalCode,
      if (city != null) 'city': city,
      if (floor != null) 'floor': floor,
      if (apartment != null) 'apartment': apartment,
      if (entrance != null) 'entrance': entrance,
      if (neighbourhood != null) 'neighbourhood': neighbourhood,
      if (status != null) 'status': status,
      if (scannedAt != null) 'scanned_at': scannedAt,
      if (requiresReview != null) 'requires_review': requiresReview,
      if (batchId != null) 'batch_id': batchId,
      if (buildingId != null) 'building_id': buildingId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ParcelsCompanion copyWith({
    Value<String>? id,
    Value<String?>? trackingNumber,
    Value<String?>? barcodeFormat,
    Value<String>? recipientName,
    Value<String>? street,
    Value<String>? buildingNumber,
    Value<String>? postalCode,
    Value<String>? city,
    Value<String?>? floor,
    Value<String?>? apartment,
    Value<String?>? entrance,
    Value<String?>? neighbourhood,
    Value<ParcelStatus>? status,
    Value<DateTime>? scannedAt,
    Value<bool>? requiresReview,
    Value<String>? batchId,
    Value<String?>? buildingId,
    Value<int>? rowid,
  }) {
    return ParcelsCompanion(
      id: id ?? this.id,
      trackingNumber: trackingNumber ?? this.trackingNumber,
      barcodeFormat: barcodeFormat ?? this.barcodeFormat,
      recipientName: recipientName ?? this.recipientName,
      street: street ?? this.street,
      buildingNumber: buildingNumber ?? this.buildingNumber,
      postalCode: postalCode ?? this.postalCode,
      city: city ?? this.city,
      floor: floor ?? this.floor,
      apartment: apartment ?? this.apartment,
      entrance: entrance ?? this.entrance,
      neighbourhood: neighbourhood ?? this.neighbourhood,
      status: status ?? this.status,
      scannedAt: scannedAt ?? this.scannedAt,
      requiresReview: requiresReview ?? this.requiresReview,
      batchId: batchId ?? this.batchId,
      buildingId: buildingId ?? this.buildingId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (trackingNumber.present) {
      map['tracking_number'] = Variable<String>(trackingNumber.value);
    }
    if (barcodeFormat.present) {
      map['barcode_format'] = Variable<String>(barcodeFormat.value);
    }
    if (recipientName.present) {
      map['recipient_name'] = Variable<String>(recipientName.value);
    }
    if (street.present) {
      map['street'] = Variable<String>(street.value);
    }
    if (buildingNumber.present) {
      map['building_number'] = Variable<String>(buildingNumber.value);
    }
    if (postalCode.present) {
      map['postal_code'] = Variable<String>(postalCode.value);
    }
    if (city.present) {
      map['city'] = Variable<String>(city.value);
    }
    if (floor.present) {
      map['floor'] = Variable<String>(floor.value);
    }
    if (apartment.present) {
      map['apartment'] = Variable<String>(apartment.value);
    }
    if (entrance.present) {
      map['entrance'] = Variable<String>(entrance.value);
    }
    if (neighbourhood.present) {
      map['neighbourhood'] = Variable<String>(neighbourhood.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(
        $ParcelsTable.$converterstatus.toSql(status.value),
      );
    }
    if (scannedAt.present) {
      map['scanned_at'] = Variable<DateTime>(scannedAt.value);
    }
    if (requiresReview.present) {
      map['requires_review'] = Variable<bool>(requiresReview.value);
    }
    if (batchId.present) {
      map['batch_id'] = Variable<String>(batchId.value);
    }
    if (buildingId.present) {
      map['building_id'] = Variable<String>(buildingId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ParcelsCompanion(')
          ..write('id: $id, ')
          ..write('trackingNumber: $trackingNumber, ')
          ..write('barcodeFormat: $barcodeFormat, ')
          ..write('recipientName: $recipientName, ')
          ..write('street: $street, ')
          ..write('buildingNumber: $buildingNumber, ')
          ..write('postalCode: $postalCode, ')
          ..write('city: $city, ')
          ..write('floor: $floor, ')
          ..write('apartment: $apartment, ')
          ..write('entrance: $entrance, ')
          ..write('neighbourhood: $neighbourhood, ')
          ..write('status: $status, ')
          ..write('scannedAt: $scannedAt, ')
          ..write('requiresReview: $requiresReview, ')
          ..write('batchId: $batchId, ')
          ..write('buildingId: $buildingId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ScanLogsTable extends ScanLogs
    with TableInfo<$ScanLogsTable, ScanLogRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ScanLogsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _trackingNumberMeta = const VerificationMeta(
    'trackingNumber',
  );
  @override
  late final GeneratedColumn<String> trackingNumber = GeneratedColumn<String>(
    'tracking_number',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _scannedAtMeta = const VerificationMeta(
    'scannedAt',
  );
  @override
  late final GeneratedColumn<DateTime> scannedAt = GeneratedColumn<DateTime>(
    'scanned_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<ScanStatus, String> scanStatus =
      GeneratedColumn<String>(
        'scan_status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<ScanStatus>($ScanLogsTable.$converterscanStatus);
  static const VerificationMeta _errorMessageMeta = const VerificationMeta(
    'errorMessage',
  );
  @override
  late final GeneratedColumn<String> errorMessage = GeneratedColumn<String>(
    'error_message',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    trackingNumber,
    scannedAt,
    scanStatus,
    errorMessage,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'scan_logs';
  @override
  VerificationContext validateIntegrity(
    Insertable<ScanLogRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('tracking_number')) {
      context.handle(
        _trackingNumberMeta,
        trackingNumber.isAcceptableOrUnknown(
          data['tracking_number']!,
          _trackingNumberMeta,
        ),
      );
    }
    if (data.containsKey('scanned_at')) {
      context.handle(
        _scannedAtMeta,
        scannedAt.isAcceptableOrUnknown(data['scanned_at']!, _scannedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_scannedAtMeta);
    }
    if (data.containsKey('error_message')) {
      context.handle(
        _errorMessageMeta,
        errorMessage.isAcceptableOrUnknown(
          data['error_message']!,
          _errorMessageMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ScanLogRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ScanLogRow(
      id:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}id'],
          )!,
      trackingNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tracking_number'],
      ),
      scannedAt:
          attachedDatabase.typeMapping.read(
            DriftSqlType.dateTime,
            data['${effectivePrefix}scanned_at'],
          )!,
      scanStatus: $ScanLogsTable.$converterscanStatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}scan_status'],
        )!,
      ),
      errorMessage: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}error_message'],
      ),
    );
  }

  @override
  $ScanLogsTable createAlias(String alias) {
    return $ScanLogsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<ScanStatus, String, String> $converterscanStatus =
      const EnumNameConverter<ScanStatus>(ScanStatus.values);
}

class ScanLogRow extends DataClass implements Insertable<ScanLogRow> {
  final String id;
  final String? trackingNumber;
  final DateTime scannedAt;
  final ScanStatus scanStatus;
  final String? errorMessage;
  const ScanLogRow({
    required this.id,
    this.trackingNumber,
    required this.scannedAt,
    required this.scanStatus,
    this.errorMessage,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || trackingNumber != null) {
      map['tracking_number'] = Variable<String>(trackingNumber);
    }
    map['scanned_at'] = Variable<DateTime>(scannedAt);
    {
      map['scan_status'] = Variable<String>(
        $ScanLogsTable.$converterscanStatus.toSql(scanStatus),
      );
    }
    if (!nullToAbsent || errorMessage != null) {
      map['error_message'] = Variable<String>(errorMessage);
    }
    return map;
  }

  ScanLogsCompanion toCompanion(bool nullToAbsent) {
    return ScanLogsCompanion(
      id: Value(id),
      trackingNumber:
          trackingNumber == null && nullToAbsent
              ? const Value.absent()
              : Value(trackingNumber),
      scannedAt: Value(scannedAt),
      scanStatus: Value(scanStatus),
      errorMessage:
          errorMessage == null && nullToAbsent
              ? const Value.absent()
              : Value(errorMessage),
    );
  }

  factory ScanLogRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ScanLogRow(
      id: serializer.fromJson<String>(json['id']),
      trackingNumber: serializer.fromJson<String?>(json['trackingNumber']),
      scannedAt: serializer.fromJson<DateTime>(json['scannedAt']),
      scanStatus: $ScanLogsTable.$converterscanStatus.fromJson(
        serializer.fromJson<String>(json['scanStatus']),
      ),
      errorMessage: serializer.fromJson<String?>(json['errorMessage']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'trackingNumber': serializer.toJson<String?>(trackingNumber),
      'scannedAt': serializer.toJson<DateTime>(scannedAt),
      'scanStatus': serializer.toJson<String>(
        $ScanLogsTable.$converterscanStatus.toJson(scanStatus),
      ),
      'errorMessage': serializer.toJson<String?>(errorMessage),
    };
  }

  ScanLogRow copyWith({
    String? id,
    Value<String?> trackingNumber = const Value.absent(),
    DateTime? scannedAt,
    ScanStatus? scanStatus,
    Value<String?> errorMessage = const Value.absent(),
  }) => ScanLogRow(
    id: id ?? this.id,
    trackingNumber:
        trackingNumber.present ? trackingNumber.value : this.trackingNumber,
    scannedAt: scannedAt ?? this.scannedAt,
    scanStatus: scanStatus ?? this.scanStatus,
    errorMessage: errorMessage.present ? errorMessage.value : this.errorMessage,
  );
  ScanLogRow copyWithCompanion(ScanLogsCompanion data) {
    return ScanLogRow(
      id: data.id.present ? data.id.value : this.id,
      trackingNumber:
          data.trackingNumber.present
              ? data.trackingNumber.value
              : this.trackingNumber,
      scannedAt: data.scannedAt.present ? data.scannedAt.value : this.scannedAt,
      scanStatus:
          data.scanStatus.present ? data.scanStatus.value : this.scanStatus,
      errorMessage:
          data.errorMessage.present
              ? data.errorMessage.value
              : this.errorMessage,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ScanLogRow(')
          ..write('id: $id, ')
          ..write('trackingNumber: $trackingNumber, ')
          ..write('scannedAt: $scannedAt, ')
          ..write('scanStatus: $scanStatus, ')
          ..write('errorMessage: $errorMessage')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, trackingNumber, scannedAt, scanStatus, errorMessage);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ScanLogRow &&
          other.id == this.id &&
          other.trackingNumber == this.trackingNumber &&
          other.scannedAt == this.scannedAt &&
          other.scanStatus == this.scanStatus &&
          other.errorMessage == this.errorMessage);
}

class ScanLogsCompanion extends UpdateCompanion<ScanLogRow> {
  final Value<String> id;
  final Value<String?> trackingNumber;
  final Value<DateTime> scannedAt;
  final Value<ScanStatus> scanStatus;
  final Value<String?> errorMessage;
  final Value<int> rowid;
  const ScanLogsCompanion({
    this.id = const Value.absent(),
    this.trackingNumber = const Value.absent(),
    this.scannedAt = const Value.absent(),
    this.scanStatus = const Value.absent(),
    this.errorMessage = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ScanLogsCompanion.insert({
    required String id,
    this.trackingNumber = const Value.absent(),
    required DateTime scannedAt,
    required ScanStatus scanStatus,
    this.errorMessage = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       scannedAt = Value(scannedAt),
       scanStatus = Value(scanStatus);
  static Insertable<ScanLogRow> custom({
    Expression<String>? id,
    Expression<String>? trackingNumber,
    Expression<DateTime>? scannedAt,
    Expression<String>? scanStatus,
    Expression<String>? errorMessage,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (trackingNumber != null) 'tracking_number': trackingNumber,
      if (scannedAt != null) 'scanned_at': scannedAt,
      if (scanStatus != null) 'scan_status': scanStatus,
      if (errorMessage != null) 'error_message': errorMessage,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ScanLogsCompanion copyWith({
    Value<String>? id,
    Value<String?>? trackingNumber,
    Value<DateTime>? scannedAt,
    Value<ScanStatus>? scanStatus,
    Value<String?>? errorMessage,
    Value<int>? rowid,
  }) {
    return ScanLogsCompanion(
      id: id ?? this.id,
      trackingNumber: trackingNumber ?? this.trackingNumber,
      scannedAt: scannedAt ?? this.scannedAt,
      scanStatus: scanStatus ?? this.scanStatus,
      errorMessage: errorMessage ?? this.errorMessage,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (trackingNumber.present) {
      map['tracking_number'] = Variable<String>(trackingNumber.value);
    }
    if (scannedAt.present) {
      map['scanned_at'] = Variable<DateTime>(scannedAt.value);
    }
    if (scanStatus.present) {
      map['scan_status'] = Variable<String>(
        $ScanLogsTable.$converterscanStatus.toSql(scanStatus.value),
      );
    }
    if (errorMessage.present) {
      map['error_message'] = Variable<String>(errorMessage.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ScanLogsCompanion(')
          ..write('id: $id, ')
          ..write('trackingNumber: $trackingNumber, ')
          ..write('scannedAt: $scannedAt, ')
          ..write('scanStatus: $scanStatus, ')
          ..write('errorMessage: $errorMessage, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AppSettingsTable extends AppSettings
    with TableInfo<$AppSettingsTable, AppSettingRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AppSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'app_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<AppSettingRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  AppSettingRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AppSettingRow(
      key:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}key'],
          )!,
      value:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}value'],
          )!,
    );
  }

  @override
  $AppSettingsTable createAlias(String alias) {
    return $AppSettingsTable(attachedDatabase, alias);
  }
}

class AppSettingRow extends DataClass implements Insertable<AppSettingRow> {
  final String key;
  final String value;
  const AppSettingRow({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  AppSettingsCompanion toCompanion(bool nullToAbsent) {
    return AppSettingsCompanion(key: Value(key), value: Value(value));
  }

  factory AppSettingRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AppSettingRow(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  AppSettingRow copyWith({String? key, String? value}) =>
      AppSettingRow(key: key ?? this.key, value: value ?? this.value);
  AppSettingRow copyWithCompanion(AppSettingsCompanion data) {
    return AppSettingRow(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppSettingRow(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppSettingRow &&
          other.key == this.key &&
          other.value == this.value);
}

class AppSettingsCompanion extends UpdateCompanion<AppSettingRow> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const AppSettingsCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AppSettingsCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<AppSettingRow> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AppSettingsCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return AppSettingsCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppSettingsCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $DeliveryBatchesTable deliveryBatches = $DeliveryBatchesTable(
    this,
  );
  late final $BuildingsTable buildings = $BuildingsTable(this);
  late final $ParcelsTable parcels = $ParcelsTable(this);
  late final $ScanLogsTable scanLogs = $ScanLogsTable(this);
  late final $AppSettingsTable appSettings = $AppSettingsTable(this);
  late final Index parcelsBatchIdIdx = Index(
    'parcels_batch_id_idx',
    'CREATE INDEX parcels_batch_id_idx ON parcels (batch_id)',
  );
  late final Index parcelsBuildingIdIdx = Index(
    'parcels_building_id_idx',
    'CREATE INDEX parcels_building_id_idx ON parcels (building_id)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    deliveryBatches,
    buildings,
    parcels,
    scanLogs,
    appSettings,
    parcelsBatchIdIdx,
    parcelsBuildingIdIdx,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'delivery_batches',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('parcels', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'buildings',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('parcels', kind: UpdateKind.update)],
    ),
  ]);
}

typedef $$DeliveryBatchesTableCreateCompanionBuilder =
    DeliveryBatchesCompanion Function({
      required String id,
      required String name,
      required DateTime deliveryDate,
      required DateTime createdAt,
      Value<int> rowid,
    });
typedef $$DeliveryBatchesTableUpdateCompanionBuilder =
    DeliveryBatchesCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<DateTime> deliveryDate,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

final class $$DeliveryBatchesTableReferences
    extends
        BaseReferences<_$AppDatabase, $DeliveryBatchesTable, DeliveryBatchRow> {
  $$DeliveryBatchesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static MultiTypedResultKey<$ParcelsTable, List<ParcelRow>> _parcelsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.parcels,
    aliasName: $_aliasNameGenerator(db.deliveryBatches.id, db.parcels.batchId),
  );

  $$ParcelsTableProcessedTableManager get parcelsRefs {
    final manager = $$ParcelsTableTableManager(
      $_db,
      $_db.parcels,
    ).filter((f) => f.batchId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_parcelsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$DeliveryBatchesTableFilterComposer
    extends Composer<_$AppDatabase, $DeliveryBatchesTable> {
  $$DeliveryBatchesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, String> get deliveryDate =>
      $composableBuilder(
        column: $table.deliveryDate,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> parcelsRefs(
    Expression<bool> Function($$ParcelsTableFilterComposer f) f,
  ) {
    final $$ParcelsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.parcels,
      getReferencedColumn: (t) => t.batchId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ParcelsTableFilterComposer(
            $db: $db,
            $table: $db.parcels,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$DeliveryBatchesTableOrderingComposer
    extends Composer<_$AppDatabase, $DeliveryBatchesTable> {
  $$DeliveryBatchesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deliveryDate => $composableBuilder(
    column: $table.deliveryDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DeliveryBatchesTableAnnotationComposer
    extends Composer<_$AppDatabase, $DeliveryBatchesTable> {
  $$DeliveryBatchesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, String> get deliveryDate =>
      $composableBuilder(
        column: $table.deliveryDate,
        builder: (column) => column,
      );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  Expression<T> parcelsRefs<T extends Object>(
    Expression<T> Function($$ParcelsTableAnnotationComposer a) f,
  ) {
    final $$ParcelsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.parcels,
      getReferencedColumn: (t) => t.batchId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ParcelsTableAnnotationComposer(
            $db: $db,
            $table: $db.parcels,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$DeliveryBatchesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DeliveryBatchesTable,
          DeliveryBatchRow,
          $$DeliveryBatchesTableFilterComposer,
          $$DeliveryBatchesTableOrderingComposer,
          $$DeliveryBatchesTableAnnotationComposer,
          $$DeliveryBatchesTableCreateCompanionBuilder,
          $$DeliveryBatchesTableUpdateCompanionBuilder,
          (DeliveryBatchRow, $$DeliveryBatchesTableReferences),
          DeliveryBatchRow,
          PrefetchHooks Function({bool parcelsRefs})
        > {
  $$DeliveryBatchesTableTableManager(
    _$AppDatabase db,
    $DeliveryBatchesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer:
              () =>
                  $$DeliveryBatchesTableFilterComposer($db: db, $table: table),
          createOrderingComposer:
              () => $$DeliveryBatchesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer:
              () => $$DeliveryBatchesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<DateTime> deliveryDate = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DeliveryBatchesCompanion(
                id: id,
                name: name,
                deliveryDate: deliveryDate,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required DateTime deliveryDate,
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => DeliveryBatchesCompanion.insert(
                id: id,
                name: name,
                deliveryDate: deliveryDate,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper:
              (p0) =>
                  p0
                      .map(
                        (e) => (
                          e.readTable(table),
                          $$DeliveryBatchesTableReferences(db, table, e),
                        ),
                      )
                      .toList(),
          prefetchHooksCallback: ({parcelsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (parcelsRefs) db.parcels],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (parcelsRefs)
                    await $_getPrefetchedData<
                      DeliveryBatchRow,
                      $DeliveryBatchesTable,
                      ParcelRow
                    >(
                      currentTable: table,
                      referencedTable: $$DeliveryBatchesTableReferences
                          ._parcelsRefsTable(db),
                      managerFromTypedResult:
                          (p0) =>
                              $$DeliveryBatchesTableReferences(
                                db,
                                table,
                                p0,
                              ).parcelsRefs,
                      referencedItemsForCurrentItem:
                          (item, referencedItems) => referencedItems.where(
                            (e) => e.batchId == item.id,
                          ),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$DeliveryBatchesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DeliveryBatchesTable,
      DeliveryBatchRow,
      $$DeliveryBatchesTableFilterComposer,
      $$DeliveryBatchesTableOrderingComposer,
      $$DeliveryBatchesTableAnnotationComposer,
      $$DeliveryBatchesTableCreateCompanionBuilder,
      $$DeliveryBatchesTableUpdateCompanionBuilder,
      (DeliveryBatchRow, $$DeliveryBatchesTableReferences),
      DeliveryBatchRow,
      PrefetchHooks Function({bool parcelsRefs})
    >;
typedef $$BuildingsTableCreateCompanionBuilder =
    BuildingsCompanion Function({
      required String id,
      required String street,
      required String buildingNumber,
      required String postalCode,
      required String city,
      Value<String?> entrance,
      required String normalizedKey,
      Value<int> rowid,
    });
typedef $$BuildingsTableUpdateCompanionBuilder =
    BuildingsCompanion Function({
      Value<String> id,
      Value<String> street,
      Value<String> buildingNumber,
      Value<String> postalCode,
      Value<String> city,
      Value<String?> entrance,
      Value<String> normalizedKey,
      Value<int> rowid,
    });

final class $$BuildingsTableReferences
    extends BaseReferences<_$AppDatabase, $BuildingsTable, BuildingRow> {
  $$BuildingsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$ParcelsTable, List<ParcelRow>> _parcelsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.parcels,
    aliasName: $_aliasNameGenerator(db.buildings.id, db.parcels.buildingId),
  );

  $$ParcelsTableProcessedTableManager get parcelsRefs {
    final manager = $$ParcelsTableTableManager(
      $_db,
      $_db.parcels,
    ).filter((f) => f.buildingId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_parcelsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$BuildingsTableFilterComposer
    extends Composer<_$AppDatabase, $BuildingsTable> {
  $$BuildingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get street => $composableBuilder(
    column: $table.street,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get buildingNumber => $composableBuilder(
    column: $table.buildingNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get postalCode => $composableBuilder(
    column: $table.postalCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get city => $composableBuilder(
    column: $table.city,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entrance => $composableBuilder(
    column: $table.entrance,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get normalizedKey => $composableBuilder(
    column: $table.normalizedKey,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> parcelsRefs(
    Expression<bool> Function($$ParcelsTableFilterComposer f) f,
  ) {
    final $$ParcelsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.parcels,
      getReferencedColumn: (t) => t.buildingId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ParcelsTableFilterComposer(
            $db: $db,
            $table: $db.parcels,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$BuildingsTableOrderingComposer
    extends Composer<_$AppDatabase, $BuildingsTable> {
  $$BuildingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get street => $composableBuilder(
    column: $table.street,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get buildingNumber => $composableBuilder(
    column: $table.buildingNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get postalCode => $composableBuilder(
    column: $table.postalCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get city => $composableBuilder(
    column: $table.city,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entrance => $composableBuilder(
    column: $table.entrance,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get normalizedKey => $composableBuilder(
    column: $table.normalizedKey,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BuildingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $BuildingsTable> {
  $$BuildingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get street =>
      $composableBuilder(column: $table.street, builder: (column) => column);

  GeneratedColumn<String> get buildingNumber => $composableBuilder(
    column: $table.buildingNumber,
    builder: (column) => column,
  );

  GeneratedColumn<String> get postalCode => $composableBuilder(
    column: $table.postalCode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get city =>
      $composableBuilder(column: $table.city, builder: (column) => column);

  GeneratedColumn<String> get entrance =>
      $composableBuilder(column: $table.entrance, builder: (column) => column);

  GeneratedColumn<String> get normalizedKey => $composableBuilder(
    column: $table.normalizedKey,
    builder: (column) => column,
  );

  Expression<T> parcelsRefs<T extends Object>(
    Expression<T> Function($$ParcelsTableAnnotationComposer a) f,
  ) {
    final $$ParcelsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.parcels,
      getReferencedColumn: (t) => t.buildingId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ParcelsTableAnnotationComposer(
            $db: $db,
            $table: $db.parcels,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$BuildingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BuildingsTable,
          BuildingRow,
          $$BuildingsTableFilterComposer,
          $$BuildingsTableOrderingComposer,
          $$BuildingsTableAnnotationComposer,
          $$BuildingsTableCreateCompanionBuilder,
          $$BuildingsTableUpdateCompanionBuilder,
          (BuildingRow, $$BuildingsTableReferences),
          BuildingRow,
          PrefetchHooks Function({bool parcelsRefs})
        > {
  $$BuildingsTableTableManager(_$AppDatabase db, $BuildingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer:
              () => $$BuildingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer:
              () => $$BuildingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer:
              () => $$BuildingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> street = const Value.absent(),
                Value<String> buildingNumber = const Value.absent(),
                Value<String> postalCode = const Value.absent(),
                Value<String> city = const Value.absent(),
                Value<String?> entrance = const Value.absent(),
                Value<String> normalizedKey = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BuildingsCompanion(
                id: id,
                street: street,
                buildingNumber: buildingNumber,
                postalCode: postalCode,
                city: city,
                entrance: entrance,
                normalizedKey: normalizedKey,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String street,
                required String buildingNumber,
                required String postalCode,
                required String city,
                Value<String?> entrance = const Value.absent(),
                required String normalizedKey,
                Value<int> rowid = const Value.absent(),
              }) => BuildingsCompanion.insert(
                id: id,
                street: street,
                buildingNumber: buildingNumber,
                postalCode: postalCode,
                city: city,
                entrance: entrance,
                normalizedKey: normalizedKey,
                rowid: rowid,
              ),
          withReferenceMapper:
              (p0) =>
                  p0
                      .map(
                        (e) => (
                          e.readTable(table),
                          $$BuildingsTableReferences(db, table, e),
                        ),
                      )
                      .toList(),
          prefetchHooksCallback: ({parcelsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (parcelsRefs) db.parcels],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (parcelsRefs)
                    await $_getPrefetchedData<
                      BuildingRow,
                      $BuildingsTable,
                      ParcelRow
                    >(
                      currentTable: table,
                      referencedTable: $$BuildingsTableReferences
                          ._parcelsRefsTable(db),
                      managerFromTypedResult:
                          (p0) =>
                              $$BuildingsTableReferences(
                                db,
                                table,
                                p0,
                              ).parcelsRefs,
                      referencedItemsForCurrentItem:
                          (item, referencedItems) => referencedItems.where(
                            (e) => e.buildingId == item.id,
                          ),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$BuildingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BuildingsTable,
      BuildingRow,
      $$BuildingsTableFilterComposer,
      $$BuildingsTableOrderingComposer,
      $$BuildingsTableAnnotationComposer,
      $$BuildingsTableCreateCompanionBuilder,
      $$BuildingsTableUpdateCompanionBuilder,
      (BuildingRow, $$BuildingsTableReferences),
      BuildingRow,
      PrefetchHooks Function({bool parcelsRefs})
    >;
typedef $$ParcelsTableCreateCompanionBuilder =
    ParcelsCompanion Function({
      required String id,
      Value<String?> trackingNumber,
      Value<String?> barcodeFormat,
      required String recipientName,
      required String street,
      required String buildingNumber,
      required String postalCode,
      required String city,
      Value<String?> floor,
      Value<String?> apartment,
      Value<String?> entrance,
      Value<String?> neighbourhood,
      required ParcelStatus status,
      required DateTime scannedAt,
      Value<bool> requiresReview,
      required String batchId,
      Value<String?> buildingId,
      Value<int> rowid,
    });
typedef $$ParcelsTableUpdateCompanionBuilder =
    ParcelsCompanion Function({
      Value<String> id,
      Value<String?> trackingNumber,
      Value<String?> barcodeFormat,
      Value<String> recipientName,
      Value<String> street,
      Value<String> buildingNumber,
      Value<String> postalCode,
      Value<String> city,
      Value<String?> floor,
      Value<String?> apartment,
      Value<String?> entrance,
      Value<String?> neighbourhood,
      Value<ParcelStatus> status,
      Value<DateTime> scannedAt,
      Value<bool> requiresReview,
      Value<String> batchId,
      Value<String?> buildingId,
      Value<int> rowid,
    });

final class $$ParcelsTableReferences
    extends BaseReferences<_$AppDatabase, $ParcelsTable, ParcelRow> {
  $$ParcelsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $DeliveryBatchesTable _batchIdTable(_$AppDatabase db) =>
      db.deliveryBatches.createAlias(
        $_aliasNameGenerator(db.parcels.batchId, db.deliveryBatches.id),
      );

  $$DeliveryBatchesTableProcessedTableManager get batchId {
    final $_column = $_itemColumn<String>('batch_id')!;

    final manager = $$DeliveryBatchesTableTableManager(
      $_db,
      $_db.deliveryBatches,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_batchIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $BuildingsTable _buildingIdTable(_$AppDatabase db) =>
      db.buildings.createAlias(
        $_aliasNameGenerator(db.parcels.buildingId, db.buildings.id),
      );

  $$BuildingsTableProcessedTableManager? get buildingId {
    final $_column = $_itemColumn<String>('building_id');
    if ($_column == null) return null;
    final manager = $$BuildingsTableTableManager(
      $_db,
      $_db.buildings,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_buildingIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ParcelsTableFilterComposer
    extends Composer<_$AppDatabase, $ParcelsTable> {
  $$ParcelsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get trackingNumber => $composableBuilder(
    column: $table.trackingNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get barcodeFormat => $composableBuilder(
    column: $table.barcodeFormat,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get recipientName => $composableBuilder(
    column: $table.recipientName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get street => $composableBuilder(
    column: $table.street,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get buildingNumber => $composableBuilder(
    column: $table.buildingNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get postalCode => $composableBuilder(
    column: $table.postalCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get city => $composableBuilder(
    column: $table.city,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get floor => $composableBuilder(
    column: $table.floor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get apartment => $composableBuilder(
    column: $table.apartment,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entrance => $composableBuilder(
    column: $table.entrance,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get neighbourhood => $composableBuilder(
    column: $table.neighbourhood,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<ParcelStatus, ParcelStatus, String>
  get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<DateTime> get scannedAt => $composableBuilder(
    column: $table.scannedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get requiresReview => $composableBuilder(
    column: $table.requiresReview,
    builder: (column) => ColumnFilters(column),
  );

  $$DeliveryBatchesTableFilterComposer get batchId {
    final $$DeliveryBatchesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.batchId,
      referencedTable: $db.deliveryBatches,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DeliveryBatchesTableFilterComposer(
            $db: $db,
            $table: $db.deliveryBatches,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$BuildingsTableFilterComposer get buildingId {
    final $$BuildingsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.buildingId,
      referencedTable: $db.buildings,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BuildingsTableFilterComposer(
            $db: $db,
            $table: $db.buildings,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ParcelsTableOrderingComposer
    extends Composer<_$AppDatabase, $ParcelsTable> {
  $$ParcelsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get trackingNumber => $composableBuilder(
    column: $table.trackingNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get barcodeFormat => $composableBuilder(
    column: $table.barcodeFormat,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get recipientName => $composableBuilder(
    column: $table.recipientName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get street => $composableBuilder(
    column: $table.street,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get buildingNumber => $composableBuilder(
    column: $table.buildingNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get postalCode => $composableBuilder(
    column: $table.postalCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get city => $composableBuilder(
    column: $table.city,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get floor => $composableBuilder(
    column: $table.floor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get apartment => $composableBuilder(
    column: $table.apartment,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entrance => $composableBuilder(
    column: $table.entrance,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get neighbourhood => $composableBuilder(
    column: $table.neighbourhood,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get scannedAt => $composableBuilder(
    column: $table.scannedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get requiresReview => $composableBuilder(
    column: $table.requiresReview,
    builder: (column) => ColumnOrderings(column),
  );

  $$DeliveryBatchesTableOrderingComposer get batchId {
    final $$DeliveryBatchesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.batchId,
      referencedTable: $db.deliveryBatches,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DeliveryBatchesTableOrderingComposer(
            $db: $db,
            $table: $db.deliveryBatches,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$BuildingsTableOrderingComposer get buildingId {
    final $$BuildingsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.buildingId,
      referencedTable: $db.buildings,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BuildingsTableOrderingComposer(
            $db: $db,
            $table: $db.buildings,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ParcelsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ParcelsTable> {
  $$ParcelsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get trackingNumber => $composableBuilder(
    column: $table.trackingNumber,
    builder: (column) => column,
  );

  GeneratedColumn<String> get barcodeFormat => $composableBuilder(
    column: $table.barcodeFormat,
    builder: (column) => column,
  );

  GeneratedColumn<String> get recipientName => $composableBuilder(
    column: $table.recipientName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get street =>
      $composableBuilder(column: $table.street, builder: (column) => column);

  GeneratedColumn<String> get buildingNumber => $composableBuilder(
    column: $table.buildingNumber,
    builder: (column) => column,
  );

  GeneratedColumn<String> get postalCode => $composableBuilder(
    column: $table.postalCode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get city =>
      $composableBuilder(column: $table.city, builder: (column) => column);

  GeneratedColumn<String> get floor =>
      $composableBuilder(column: $table.floor, builder: (column) => column);

  GeneratedColumn<String> get apartment =>
      $composableBuilder(column: $table.apartment, builder: (column) => column);

  GeneratedColumn<String> get entrance =>
      $composableBuilder(column: $table.entrance, builder: (column) => column);

  GeneratedColumn<String> get neighbourhood => $composableBuilder(
    column: $table.neighbourhood,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<ParcelStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<DateTime> get scannedAt =>
      $composableBuilder(column: $table.scannedAt, builder: (column) => column);

  GeneratedColumn<bool> get requiresReview => $composableBuilder(
    column: $table.requiresReview,
    builder: (column) => column,
  );

  $$DeliveryBatchesTableAnnotationComposer get batchId {
    final $$DeliveryBatchesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.batchId,
      referencedTable: $db.deliveryBatches,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DeliveryBatchesTableAnnotationComposer(
            $db: $db,
            $table: $db.deliveryBatches,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$BuildingsTableAnnotationComposer get buildingId {
    final $$BuildingsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.buildingId,
      referencedTable: $db.buildings,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BuildingsTableAnnotationComposer(
            $db: $db,
            $table: $db.buildings,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ParcelsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ParcelsTable,
          ParcelRow,
          $$ParcelsTableFilterComposer,
          $$ParcelsTableOrderingComposer,
          $$ParcelsTableAnnotationComposer,
          $$ParcelsTableCreateCompanionBuilder,
          $$ParcelsTableUpdateCompanionBuilder,
          (ParcelRow, $$ParcelsTableReferences),
          ParcelRow,
          PrefetchHooks Function({bool batchId, bool buildingId})
        > {
  $$ParcelsTableTableManager(_$AppDatabase db, $ParcelsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer:
              () => $$ParcelsTableFilterComposer($db: db, $table: table),
          createOrderingComposer:
              () => $$ParcelsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer:
              () => $$ParcelsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> trackingNumber = const Value.absent(),
                Value<String?> barcodeFormat = const Value.absent(),
                Value<String> recipientName = const Value.absent(),
                Value<String> street = const Value.absent(),
                Value<String> buildingNumber = const Value.absent(),
                Value<String> postalCode = const Value.absent(),
                Value<String> city = const Value.absent(),
                Value<String?> floor = const Value.absent(),
                Value<String?> apartment = const Value.absent(),
                Value<String?> entrance = const Value.absent(),
                Value<String?> neighbourhood = const Value.absent(),
                Value<ParcelStatus> status = const Value.absent(),
                Value<DateTime> scannedAt = const Value.absent(),
                Value<bool> requiresReview = const Value.absent(),
                Value<String> batchId = const Value.absent(),
                Value<String?> buildingId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ParcelsCompanion(
                id: id,
                trackingNumber: trackingNumber,
                barcodeFormat: barcodeFormat,
                recipientName: recipientName,
                street: street,
                buildingNumber: buildingNumber,
                postalCode: postalCode,
                city: city,
                floor: floor,
                apartment: apartment,
                entrance: entrance,
                neighbourhood: neighbourhood,
                status: status,
                scannedAt: scannedAt,
                requiresReview: requiresReview,
                batchId: batchId,
                buildingId: buildingId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> trackingNumber = const Value.absent(),
                Value<String?> barcodeFormat = const Value.absent(),
                required String recipientName,
                required String street,
                required String buildingNumber,
                required String postalCode,
                required String city,
                Value<String?> floor = const Value.absent(),
                Value<String?> apartment = const Value.absent(),
                Value<String?> entrance = const Value.absent(),
                Value<String?> neighbourhood = const Value.absent(),
                required ParcelStatus status,
                required DateTime scannedAt,
                Value<bool> requiresReview = const Value.absent(),
                required String batchId,
                Value<String?> buildingId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ParcelsCompanion.insert(
                id: id,
                trackingNumber: trackingNumber,
                barcodeFormat: barcodeFormat,
                recipientName: recipientName,
                street: street,
                buildingNumber: buildingNumber,
                postalCode: postalCode,
                city: city,
                floor: floor,
                apartment: apartment,
                entrance: entrance,
                neighbourhood: neighbourhood,
                status: status,
                scannedAt: scannedAt,
                requiresReview: requiresReview,
                batchId: batchId,
                buildingId: buildingId,
                rowid: rowid,
              ),
          withReferenceMapper:
              (p0) =>
                  p0
                      .map(
                        (e) => (
                          e.readTable(table),
                          $$ParcelsTableReferences(db, table, e),
                        ),
                      )
                      .toList(),
          prefetchHooksCallback: ({batchId = false, buildingId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                T extends TableManagerState<
                  dynamic,
                  dynamic,
                  dynamic,
                  dynamic,
                  dynamic,
                  dynamic,
                  dynamic,
                  dynamic,
                  dynamic,
                  dynamic,
                  dynamic
                >
              >(state) {
                if (batchId) {
                  state =
                      state.withJoin(
                            currentTable: table,
                            currentColumn: table.batchId,
                            referencedTable: $$ParcelsTableReferences
                                ._batchIdTable(db),
                            referencedColumn:
                                $$ParcelsTableReferences._batchIdTable(db).id,
                          )
                          as T;
                }
                if (buildingId) {
                  state =
                      state.withJoin(
                            currentTable: table,
                            currentColumn: table.buildingId,
                            referencedTable: $$ParcelsTableReferences
                                ._buildingIdTable(db),
                            referencedColumn:
                                $$ParcelsTableReferences
                                    ._buildingIdTable(db)
                                    .id,
                          )
                          as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$ParcelsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ParcelsTable,
      ParcelRow,
      $$ParcelsTableFilterComposer,
      $$ParcelsTableOrderingComposer,
      $$ParcelsTableAnnotationComposer,
      $$ParcelsTableCreateCompanionBuilder,
      $$ParcelsTableUpdateCompanionBuilder,
      (ParcelRow, $$ParcelsTableReferences),
      ParcelRow,
      PrefetchHooks Function({bool batchId, bool buildingId})
    >;
typedef $$ScanLogsTableCreateCompanionBuilder =
    ScanLogsCompanion Function({
      required String id,
      Value<String?> trackingNumber,
      required DateTime scannedAt,
      required ScanStatus scanStatus,
      Value<String?> errorMessage,
      Value<int> rowid,
    });
typedef $$ScanLogsTableUpdateCompanionBuilder =
    ScanLogsCompanion Function({
      Value<String> id,
      Value<String?> trackingNumber,
      Value<DateTime> scannedAt,
      Value<ScanStatus> scanStatus,
      Value<String?> errorMessage,
      Value<int> rowid,
    });

class $$ScanLogsTableFilterComposer
    extends Composer<_$AppDatabase, $ScanLogsTable> {
  $$ScanLogsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get trackingNumber => $composableBuilder(
    column: $table.trackingNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get scannedAt => $composableBuilder(
    column: $table.scannedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<ScanStatus, ScanStatus, String>
  get scanStatus => $composableBuilder(
    column: $table.scanStatus,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get errorMessage => $composableBuilder(
    column: $table.errorMessage,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ScanLogsTableOrderingComposer
    extends Composer<_$AppDatabase, $ScanLogsTable> {
  $$ScanLogsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get trackingNumber => $composableBuilder(
    column: $table.trackingNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get scannedAt => $composableBuilder(
    column: $table.scannedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scanStatus => $composableBuilder(
    column: $table.scanStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get errorMessage => $composableBuilder(
    column: $table.errorMessage,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ScanLogsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ScanLogsTable> {
  $$ScanLogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get trackingNumber => $composableBuilder(
    column: $table.trackingNumber,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get scannedAt =>
      $composableBuilder(column: $table.scannedAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<ScanStatus, String> get scanStatus =>
      $composableBuilder(
        column: $table.scanStatus,
        builder: (column) => column,
      );

  GeneratedColumn<String> get errorMessage => $composableBuilder(
    column: $table.errorMessage,
    builder: (column) => column,
  );
}

class $$ScanLogsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ScanLogsTable,
          ScanLogRow,
          $$ScanLogsTableFilterComposer,
          $$ScanLogsTableOrderingComposer,
          $$ScanLogsTableAnnotationComposer,
          $$ScanLogsTableCreateCompanionBuilder,
          $$ScanLogsTableUpdateCompanionBuilder,
          (
            ScanLogRow,
            BaseReferences<_$AppDatabase, $ScanLogsTable, ScanLogRow>,
          ),
          ScanLogRow,
          PrefetchHooks Function()
        > {
  $$ScanLogsTableTableManager(_$AppDatabase db, $ScanLogsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer:
              () => $$ScanLogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer:
              () => $$ScanLogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer:
              () => $$ScanLogsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> trackingNumber = const Value.absent(),
                Value<DateTime> scannedAt = const Value.absent(),
                Value<ScanStatus> scanStatus = const Value.absent(),
                Value<String?> errorMessage = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ScanLogsCompanion(
                id: id,
                trackingNumber: trackingNumber,
                scannedAt: scannedAt,
                scanStatus: scanStatus,
                errorMessage: errorMessage,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> trackingNumber = const Value.absent(),
                required DateTime scannedAt,
                required ScanStatus scanStatus,
                Value<String?> errorMessage = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ScanLogsCompanion.insert(
                id: id,
                trackingNumber: trackingNumber,
                scannedAt: scannedAt,
                scanStatus: scanStatus,
                errorMessage: errorMessage,
                rowid: rowid,
              ),
          withReferenceMapper:
              (p0) =>
                  p0
                      .map(
                        (e) => (
                          e.readTable(table),
                          BaseReferences(db, table, e),
                        ),
                      )
                      .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ScanLogsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ScanLogsTable,
      ScanLogRow,
      $$ScanLogsTableFilterComposer,
      $$ScanLogsTableOrderingComposer,
      $$ScanLogsTableAnnotationComposer,
      $$ScanLogsTableCreateCompanionBuilder,
      $$ScanLogsTableUpdateCompanionBuilder,
      (ScanLogRow, BaseReferences<_$AppDatabase, $ScanLogsTable, ScanLogRow>),
      ScanLogRow,
      PrefetchHooks Function()
    >;
typedef $$AppSettingsTableCreateCompanionBuilder =
    AppSettingsCompanion Function({
      required String key,
      required String value,
      Value<int> rowid,
    });
typedef $$AppSettingsTableUpdateCompanionBuilder =
    AppSettingsCompanion Function({
      Value<String> key,
      Value<String> value,
      Value<int> rowid,
    });

class $$AppSettingsTableFilterComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AppSettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AppSettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$AppSettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AppSettingsTable,
          AppSettingRow,
          $$AppSettingsTableFilterComposer,
          $$AppSettingsTableOrderingComposer,
          $$AppSettingsTableAnnotationComposer,
          $$AppSettingsTableCreateCompanionBuilder,
          $$AppSettingsTableUpdateCompanionBuilder,
          (
            AppSettingRow,
            BaseReferences<_$AppDatabase, $AppSettingsTable, AppSettingRow>,
          ),
          AppSettingRow,
          PrefetchHooks Function()
        > {
  $$AppSettingsTableTableManager(_$AppDatabase db, $AppSettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer:
              () => $$AppSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer:
              () => $$AppSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer:
              () =>
                  $$AppSettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> key = const Value.absent(),
                Value<String> value = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AppSettingsCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback:
              ({
                required String key,
                required String value,
                Value<int> rowid = const Value.absent(),
              }) => AppSettingsCompanion.insert(
                key: key,
                value: value,
                rowid: rowid,
              ),
          withReferenceMapper:
              (p0) =>
                  p0
                      .map(
                        (e) => (
                          e.readTable(table),
                          BaseReferences(db, table, e),
                        ),
                      )
                      .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AppSettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AppSettingsTable,
      AppSettingRow,
      $$AppSettingsTableFilterComposer,
      $$AppSettingsTableOrderingComposer,
      $$AppSettingsTableAnnotationComposer,
      $$AppSettingsTableCreateCompanionBuilder,
      $$AppSettingsTableUpdateCompanionBuilder,
      (
        AppSettingRow,
        BaseReferences<_$AppDatabase, $AppSettingsTable, AppSettingRow>,
      ),
      AppSettingRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$DeliveryBatchesTableTableManager get deliveryBatches =>
      $$DeliveryBatchesTableTableManager(_db, _db.deliveryBatches);
  $$BuildingsTableTableManager get buildings =>
      $$BuildingsTableTableManager(_db, _db.buildings);
  $$ParcelsTableTableManager get parcels =>
      $$ParcelsTableTableManager(_db, _db.parcels);
  $$ScanLogsTableTableManager get scanLogs =>
      $$ScanLogsTableTableManager(_db, _db.scanLogs);
  $$AppSettingsTableTableManager get appSettings =>
      $$AppSettingsTableTableManager(_db, _db.appSettings);
}
