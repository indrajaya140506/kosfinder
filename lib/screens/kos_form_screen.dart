import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../models/kos_model.dart';
import '../providers/owner_kos_provider.dart';
import '../repositories/kos_repository.dart';

typedef KosPhotoPicker = Future<List<XFile>> Function({int? limit});

class KosFormScreen extends StatefulWidget {
  const KosFormScreen({super.key, this.kos, this.pickImages});

  final KosModel? kos;
  final KosPhotoPicker? pickImages;

  @override
  State<KosFormScreen> createState() => _KosFormScreenState();
}

class _KosFormScreenState extends State<KosFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _priceController;
  late final TextEditingController _cityController;
  late final TextEditingController _districtController;
  late final TextEditingController _addressController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _facilitiesController;
  late final TextEditingController _phoneController;
  late final TextEditingController _availableRoomsController;
  late String _type;
  late String _status;
  late final List<String> _retainedPhotoUrls;
  final List<XFile> _newPhotos = [];
  String? _photoError;

  bool get _isEditing => widget.kos != null;
  int get _photoCount => _retainedPhotoUrls.length + _newPhotos.length;

  @override
  void initState() {
    super.initState();
    final kos = widget.kos;
    _nameController = TextEditingController(text: kos?.name ?? '');
    _priceController = TextEditingController(
      text: kos?.monthlyPrice.toString() ?? '',
    );
    _cityController = TextEditingController(text: kos?.city ?? '');
    _districtController = TextEditingController(text: kos?.district ?? '');
    _addressController = TextEditingController(text: kos?.address ?? '');
    _descriptionController = TextEditingController(
      text: kos?.description ?? '',
    );
    _facilitiesController = TextEditingController(
      text: kos?.facilities.join(', ') ?? '',
    );
    _phoneController = TextEditingController(text: kos?.contactPhone ?? '');
    _availableRoomsController = TextEditingController(
      text: kos?.availableRooms.toString() ?? '',
    );
    _type = kos?.type ?? 'putra';
    _status = kos?.status ?? 'tersedia';
    _retainedPhotoUrls = List.of(kos?.photoUrls ?? const []);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _cityController.dispose();
    _districtController.dispose();
    _addressController.dispose();
    _descriptionController.dispose();
    _facilitiesController.dispose();
    _phoneController.dispose();
    _availableRoomsController.dispose();
    super.dispose();
  }

  Future<void> _pickPhotos() async {
    final remaining = OwnerKosProvider.maxPhotoCount - _photoCount;
    if (remaining <= 0) {
      setState(() => _photoError = 'Maksimal 5 foto untuk setiap kos.');
      return;
    }

    try {
      final selected = widget.pickImages == null
          ? await ImagePicker().pickMultiImage(
              limit: remaining,
              maxWidth: 1600,
              maxHeight: 1600,
              imageQuality: 85,
            )
          : await widget.pickImages!(limit: remaining);
      if (!mounted || selected.isEmpty) return;
      setState(() {
        _newPhotos.addAll(selected.take(remaining));
        _photoError = null;
      });
    } on Exception {
      if (!mounted) return;
      setState(
        () => _photoError =
            'Gagal memilih foto. Periksa izin galeri lalu coba lagi.',
      );
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final provider = context.read<OwnerKosProvider>();
    final data = KosWriteData(
      name: _nameController.text,
      type: _type,
      monthlyPrice: int.tryParse(_priceController.text.trim()) ?? 0,
      city: _cityController.text,
      district: _districtController.text,
      address: _addressController.text,
      description: _descriptionController.text,
      facilities: _facilitiesController.text
          .split(',')
          .map((facility) => facility.trim())
          .where((facility) => facility.isNotEmpty),
      contactPhone: _phoneController.text,
      availableRooms: int.tryParse(_availableRoomsController.text.trim()) ?? 0,
      status: _status,
    );

    final succeeded = _isEditing
        ? await provider.updateKos(
            widget.kos!.id,
            data,
            retainedPhotoUrls: _retainedPhotoUrls,
            newPhotos: _newPhotos,
          )
        : await provider.createKos(data, photos: _newPhotos);

    if (mounted && succeeded) {
      Navigator.of(context).pop(true);
    }
  }

  String? _requiredText(String? value, String label) {
    if (value == null || value.trim().isEmpty) {
      return '$label wajib diisi.';
    }
    return null;
  }

  String? _positiveInteger(String? value) {
    final number = int.tryParse(value?.trim() ?? '');
    if (number == null || number <= 0) {
      return 'Masukkan angka lebih dari 0.';
    }
    return null;
  }

  String? _nonNegativeInteger(String? value) {
    final number = int.tryParse(value?.trim() ?? '');
    if (number == null || number < 0) {
      return 'Masukkan angka 0 atau lebih.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<OwnerKosProvider>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Ubah Kos' : 'Tambah Kos')),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  key: const ValueKey('kos-name-field'),
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Nama kos',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => _requiredText(value, 'Nama kos'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  key: const ValueKey('kos-type-field'),
                  initialValue: _type,
                  decoration: const InputDecoration(
                    labelText: 'Jenis kos',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'putra', child: Text('Putra')),
                    DropdownMenuItem(value: 'putri', child: Text('Putri')),
                    DropdownMenuItem(value: 'campur', child: Text('Campur')),
                  ],
                  onChanged: provider.isLoading
                      ? null
                      : (value) {
                          if (value != null) setState(() => _type = value);
                        },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const ValueKey('kos-price-field'),
                  controller: _priceController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Harga per bulan (Rp)',
                    border: OutlineInputBorder(),
                  ),
                  validator: _positiveInteger,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const ValueKey('kos-city-field'),
                  controller: _cityController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Kota',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => _requiredText(value, 'Kota'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const ValueKey('kos-district-field'),
                  controller: _districtController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Kecamatan',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => _requiredText(value, 'Kecamatan'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const ValueKey('kos-address-field'),
                  controller: _addressController,
                  minLines: 2,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Alamat lengkap',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => _requiredText(value, 'Alamat'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const ValueKey('kos-description-field'),
                  controller: _descriptionController,
                  minLines: 3,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    labelText: 'Deskripsi',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => _requiredText(value, 'Deskripsi'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const ValueKey('kos-facilities-field'),
                  controller: _facilitiesController,
                  decoration: const InputDecoration(
                    labelText: 'Fasilitas (pisahkan dengan koma)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const ValueKey('kos-phone-field'),
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Nomor telepon Owner',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => _requiredText(value, 'Nomor telepon'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const ValueKey('kos-available-rooms-field'),
                  controller: _availableRoomsController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Jumlah kamar tersedia',
                    border: OutlineInputBorder(),
                  ),
                  validator: _nonNegativeInteger,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  key: const ValueKey('kos-status-field'),
                  initialValue: _status,
                  decoration: const InputDecoration(
                    labelText: 'Status kos',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'tersedia',
                      child: Text('Tersedia'),
                    ),
                    DropdownMenuItem(value: 'penuh', child: Text('Penuh')),
                    DropdownMenuItem(
                      value: 'nonaktif',
                      child: Text('Nonaktif'),
                    ),
                  ],
                  onChanged: provider.isLoading
                      ? null
                      : (value) {
                          if (value != null) setState(() => _status = value);
                        },
                ),
                const SizedBox(height: 20),
                Align(
                  key: const ValueKey('kos-photo-count'),
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Foto ($_photoCount/${OwnerKosProvider.maxPhotoCount})',
                  ),
                ),
                if (_retainedPhotoUrls.isNotEmpty || _newPhotos.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (
                        var index = 0;
                        index < _retainedPhotoUrls.length;
                        index++
                      )
                        InputChip(
                          key: ValueKey('existing-photo-$index'),
                          label: Text('Foto tersimpan ${index + 1}'),
                          onDeleted: provider.isLoading
                              ? null
                              : () => setState(
                                  () => _retainedPhotoUrls.removeAt(index),
                                ),
                        ),
                      for (var index = 0; index < _newPhotos.length; index++)
                        InputChip(
                          key: ValueKey('new-photo-$index'),
                          label: Text(_newPhotos[index].name),
                          onDeleted: provider.isLoading
                              ? null
                              : () =>
                                    setState(() => _newPhotos.removeAt(index)),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  key: const ValueKey('kos-add-photo'),
                  onPressed: provider.isLoading ? null : _pickPhotos,
                  icon: const Icon(Icons.add_photo_alternate_outlined),
                  label: const Text('Pilih foto dari galeri'),
                ),
                if (_photoError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _photoError!,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ],
                if (provider.errorMessage != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    provider.errorMessage!,
                    key: const ValueKey('owner-kos-form-error'),
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ],
                const SizedBox(height: 20),
                FilledButton(
                  key: const ValueKey('kos-form-submit'),
                  onPressed: provider.isLoading ? null : _save,
                  child: provider.isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(_isEditing ? 'Simpan Perubahan' : 'Simpan Kos'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
