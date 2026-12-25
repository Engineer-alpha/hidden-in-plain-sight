import 'package:campuschronicles_client/campuschronicles_client.dart';
import 'package:flutter/material.dart';

import '../client.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  final _passcodeController = TextEditingController();
  List<Place>? _pending;
  String? _error;
  bool _loading = false;

  @override
  void dispose() {
    _passcodeController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final places = await client.place.getPendingPlaces(
        _passcodeController.text,
      );
      if (mounted) setState(() => _pending = places);
    } catch (error) {
      if (mounted) setState(() => _error = 'Could not load: $error');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _approve(Place place) async {
    try {
      await client.place.approvePlace(
        _passcodeController.text,
        place.id!,
      );
      await _load();
    } catch (error) {
      if (mounted) setState(() => _error = 'Could not approve: $error');
    }
  }

  Future<void> _reject(Place place) async {
    try {
      await client.place.rejectPlace(
        _passcodeController.text,
        place.id!,
      );
      await _load();
    } catch (error) {
      if (mounted) setState(() => _error = 'Could not reject: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Review stories')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _passcodeController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Admin passcode',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _loading ? null : _load,
                  child: const Text('Load'),
                ),
              ],
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                _error!,
                style: const TextStyle(color: Colors.red),
              ),
            ),
          Expanded(
            child: _pending == null
                ? const Center(child: Text('Enter the passcode and load.'))
                : ListView(
                    children: [
                      for (final place in _pending!)
                        Card(
                          margin: const EdgeInsets.all(8),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  place.title,
                                  style: Theme.of(
                                    context,
                                  ).textTheme.titleMedium,
                                ),
                                const SizedBox(height: 8),
                                Text(place.story),
                                const SizedBox(height: 8),
                                Text('Source: ${place.source}'),
                                Text(
                                  'Location: ${place.latitude.toStringAsFixed(5)}, '
                                  '${place.longitude.toStringAsFixed(5)}',
                                ),
                                Row(
                                  children: [
                                    TextButton(
                                      onPressed: () => _approve(place),
                                      child: const Text('Approve'),
                                    ),
                                    TextButton(
                                      onPressed: () => _reject(place),
                                      child: const Text('Reject'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
