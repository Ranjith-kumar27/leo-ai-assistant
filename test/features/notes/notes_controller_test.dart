import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leo_ai_assistant/core/utils/id_generator.dart';
import 'package:leo_ai_assistant/di/providers.dart';
import 'package:leo_ai_assistant/features/notes/presentation/controllers/notes_controller.dart';

import '../../helpers/fake_local_storage.dart';

class _SeqIds implements IdGenerator {
  int _n = 0;

  @override
  String nextId() => 'note-${++_n}';
}

void main() {
  group('NotesController', () {
    test('normalizes tags and sorts pinned notes first', () async {
      final container = ProviderContainer(
        overrides: [
          localStorageProvider.overrideWithValue(FakeLocalStorage()),
          idGeneratorProvider.overrideWithValue(_SeqIds()),
          clockProvider.overrideWithValue(() => DateTime(2026, 12, 29, 10, 0)),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(notesControllerProvider.notifier);
      final first = await notifier.addNote(
        title: 'First note',
        content: 'Alpha',
        tags: const <String>['#Flutter', ' flutter ', 'Mobile'],
      );
      await notifier.addNote(title: 'Second note', content: 'Beta');

      expect(first.valueOrNull!.tags, equals(<String>['flutter', 'mobile']));

      await notifier.togglePin(first.valueOrNull!.id);
      final filtered = container.read(notesControllerProvider).filteredItems;
      expect(filtered.first.title, 'First note');

      notifier.setSearchQuery('beta');
      expect(container.read(notesControllerProvider).filteredItems.length, 1);
      expect(
        container.read(notesControllerProvider).filteredItems.first.title,
        'Second note',
      );
    });
  });
}
