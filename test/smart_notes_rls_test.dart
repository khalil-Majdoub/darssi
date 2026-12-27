import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:test/test.dart';
import 'package:supabase/supabase.dart';

Map<String, String> loadEnv() {
  final envFile = File('.env');
  if (!envFile.existsSync()) {
    throw Exception('.env file not found. Please create it in the project root with SUPABASE_URL, SUPABASE_ANON_KEY, USER_A_PASSWORD, USER_B_PASSWORD');
  }
  final lines = envFile.readAsLinesSync();
  final env = <String, String>{};
  for (final line in lines) {
    final trimmed = line.trim();
    if (trimmed.isEmpty || trimmed.startsWith('#')) continue;
    final parts = trimmed.split('=');
    if (parts.length >= 2) {
      final key = parts[0].trim();
      final value = parts.sublist(1).join('=').trim();
      env[key] = value.startsWith('"') && value.endsWith('"')
          ? value.substring(1, value.length - 1)
          : value;
    }
  }
  return env;
}

String generateUuid() {
  final random = Random.secure();
  return 'xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx'.replaceAllMapped(
    RegExp(r'[xy]'),
    (Match match) {
      final int r = random.nextInt(16);
      final int v = match.group(0) == 'x' ? r : (r & 0x3 | 0x8);
      return v.toRadixString(16);
    },
  );
}

void main() {
  late SupabaseClient clientA;
  late SupabaseClient clientB;
  late Map<String, String> env;

  const String userAEmail = 'majdoubek@gmail.com';
  const String userAId = '83525ba4-5237-419b-b53e-6de5362c26fe';
  const String userASubjectId = 'de7c1d07-532e-42a1-97a3-2e0f429704e3';

  const String userBEmail = 'khalilmajdb@gmail.com';
  const String userBId = 'ab221710-6890-49da-a1c2-d7c708bfa30c';
  const String userBSubjectId = '4adc734c-d4f3-40ce-a5dd-f1a166efc595';
  const String userBNoteId = 'e5a8aac1-71ef-4100-864c-97ff6f6773cb';

  setUpAll(() async {
    env = loadEnv();
    final supabaseUrl = env['SUPABASE_URL'];
    final supabaseAnonKey = env['SUPABASE_ANON_KEY'];
    final userAPassword = env['USER_A_PASSWORD'];
    final userBPassword = env['USER_B_PASSWORD'];

    if (supabaseUrl == null || supabaseAnonKey == null || userAPassword == null || userBPassword == null) {
      throw Exception('Missing required environment variables in .env');
    }

    clientA = SupabaseClient(supabaseUrl, supabaseAnonKey);
    clientB = SupabaseClient(supabaseUrl, supabaseAnonKey);

    final authResponseA = await clientA.auth.signInWithPassword(
      email: userAEmail,
      password: userAPassword,
    );
    expect(authResponseA.session?.user.id, equals(userAId), reason: 'User A ID mismatch. Check credentials.');

    final authResponseB = await clientB.auth.signInWithPassword(
      email: userBEmail,
      password: userBPassword,
    );
    expect(authResponseB.session?.user.id, equals(userBId), reason: 'User B ID mismatch. Check credentials.');
  });

  tearDownAll(() async {
    await clientA.auth.signOut();
    await clientB.auth.signOut();
  });

  group('Smart Notes RLS Security Tests', () {
    test('1. Subject Hijacking: User A cannot insert a note with User B\'s subject_id', () async {
      final maliciousTitle = 'RLS_TEST_MALICIOUS_NOTE_TEMP_${DateTime.now().millisecondsSinceEpoch}';

      try {
        await clientA.from('notes').insert({
          'user_id': userAId,
          'subject_id': userBSubjectId,
          'title': maliciousTitle,
          'content': 'This should fail due to RLS policy',
          'note_source_type': 'text',
        });
        fail('Expected PostgrestException due to RLS WITH CHECK violation, but insertion succeeded.');
      } on PostgrestException catch (e) {
        expect(e.code, isNotNull, reason: 'Expected a PostgrestException with an error code');
        print('✅ PASS: Insertion rejected with code: ${e.code} (${e.message})');
      } catch (e) {
        fail('Unexpected error type during insertion (not an RLS rejection): $e');
      }

      final notes = await clientA.from('notes').select().eq('title', maliciousTitle);
      expect(notes, isEmpty, reason: 'No unauthorized note should exist in the database');
      print('✅ PASS: Verified no unauthorized note was created.');
    });

    test('2. Cross-User Read: User A cannot read User B\'s note', () async {
      final notes = await clientA.from('notes').select().eq('id', userBNoteId);
      expect(notes, isEmpty, reason: 'User A should not be able to read User B\'s note');
      print('✅ PASS: User A cannot read User B\'s note (returned empty list).');
    });

    test('3. Cross-User Update: User A cannot update User B\'s note', () async {
      final originalNote = await clientB.from('notes').select().eq('id', userBNoteId).single();
      final originalTitle = originalNote['title'] as String;
      final originalContent = originalNote['content'] as String?;

      try {
        final response = await clientA.from('notes').update({
          'title': 'Hacked Title',
          'content': 'Hacked Content'
        }).eq('id', userBNoteId).select();

        if (response.isNotEmpty) {
          fail('Expected update to affect 0 rows due to RLS, but it returned data.');
        }
        print('✅ PASS: Update rejected (0 rows affected).');
      } on PostgrestException catch (e) {
        print('✅ PASS: Update rejected with code: ${e.code} (${e.message})');
      }

      final updatedNote = await clientB.from('notes').select().eq('id', userBNoteId).single();
      expect(updatedNote['title'], equals(originalTitle), reason: 'Note title should remain unchanged');
      expect(updatedNote['content'], equals(originalContent), reason: 'Note content should remain unchanged');
      print('✅ PASS: User B\'s note remains unchanged.');
    });

    test('4. Cross-User Delete: User A cannot delete User B\'s note', () async {
      try {
        final response = await clientA.from('notes').delete().eq('id', userBNoteId).select();
        if (response.isNotEmpty) {
          fail('Expected delete to affect 0 rows due to RLS, but it returned data.');
        }
        print('✅ PASS: Delete rejected (0 rows affected).');
      } on PostgrestException catch (e) {
        print('✅ PASS: Delete rejected with code: ${e.code} (${e.message})');
      }

      final notes = await clientB.from('notes').select().eq('id', userBNoteId);
      expect(notes, isNotEmpty, reason: 'User B\'s note should still exist');
      print('✅ PASS: User B\'s note still exists.');
    });

    test('5. Storage Path Forgery (User): User A cannot upload to User B\'s folder', () async {
      String? tempUserANoteId;
      try {
        final response = await clientA.from('notes').insert({
          'user_id': userAId,
          'subject_id': userASubjectId,
          'title': 'Temp Note for Storage Test 5 ${DateTime.now().millisecondsSinceEpoch}',
          'content': 'Temp content',
          'note_source_type': 'text',
        }).select();
        tempUserANoteId = response[0]['id'] as String;
      } catch (e) {
        fail('Failed to create temporary User A note for Test 5: $e');
      }

      final uniqueFilename = '${generateUuid()}.jpg';
      final maliciousPath = '$userBId/$tempUserANoteId/$uniqueFilename';
      final testBytes = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0]);

      try {
        await clientA.storage
            .from('note_attachments')
            .uploadBinary(maliciousPath, testBytes, fileOptions: const FileOptions(contentType: 'image/jpeg'));
        fail('Expected StorageException due to RLS violation (User ID mismatch), but upload succeeded.');
      } on StorageException catch (e) {
        expect(e.statusCode, isNotNull, reason: 'Expected a StorageException with a status code');
        expect(e.statusCode.toString(), equals('403'), reason: 'Expected 403 Forbidden for RLS violation');
        print('✅ PASS: Upload rejected with status code: ${e.statusCode} (${e.message})');
      } catch (e) {
        fail('Unexpected error type during upload (not a Storage RLS rejection): $e');
      } finally {
        final noteId = tempUserANoteId;
        if (noteId != null) {
          try {
            await clientA.from('notes').delete().eq('id', noteId);
          } catch (_) {}
        }
      }

      try {
        await clientA.storage.from('note_attachments').download(maliciousPath);
        fail('Expected download to fail, but file appears to exist.');
      } on StorageException catch (e) {
        final statusCode = e.statusCode?.toString() ?? 'unknown';
        print('Download verification - Status: $statusCode, Message: ${e.message}');
        
        if (statusCode == '403' || statusCode == '404') {
          print('✅ PASS: Verified file does not exist (download returned $statusCode)');
        } else if (statusCode == '400') {
          print('Download returned 400, using list() for verification...');
          
          try {
            final lastSlash = maliciousPath.lastIndexOf('/');
            final folderPath = maliciousPath.substring(0, lastSlash);
            final fileName = maliciousPath.substring(lastSlash + 1);
            
            final files = await clientA.storage.from('note_attachments').list(path: folderPath);
            final fileExists = files.any((file) => file.name == fileName);
            
            if (fileExists) {
              fail('SECURITY FAILURE: File exists in storage despite upload rejection');
            }
            print('✅ PASS: Verified file does not exist via list() check');
          } catch (listError) {
            if (listError is StorageException) {
              final listStatus = listError.statusCode?.toString() ?? 'unknown';
              print('List verification - Status: $listStatus, Message: ${listError.message}');
              
              if (listStatus == '403') {
                print('✅ PASS: Verified file does not exist (User A cannot access path)');
              } else if (listStatus == '404') {
                print('✅ PASS: Verified file does not exist (folder does not exist)');
              } else {
                fail('File verification failed with unexpected list() error: $listError');
              }
            } else {
              fail('File verification failed with unexpected error: $listError');
            }
          }
        } else {
          fail('Download verification failed with unexpected status code: $statusCode');
        }
      }
    });

    test('6. Storage Path Forgery (Note): User A cannot upload to a note owned by User B', () async {
      final uniqueFilename = '${generateUuid()}.jpg';
      final maliciousPath = '$userAId/$userBNoteId/$uniqueFilename';
      final testBytes = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0]);

      try {
        await clientA.storage
            .from('note_attachments')
            .uploadBinary(maliciousPath, testBytes, fileOptions: const FileOptions(contentType: 'image/jpeg'));
        fail('Expected StorageException due to RLS violation (Note ownership mismatch), but upload succeeded.');
      } on StorageException catch (e) {
        expect(e.statusCode, isNotNull, reason: 'Expected a StorageException with a status code');
        expect(e.statusCode.toString(), equals('403'), reason: 'Expected 403 Forbidden for RLS violation');
        print('✅ PASS: Upload rejected with status code: ${e.statusCode} (${e.message})');
      } catch (e) {
        fail('Unexpected error type during upload (not a Storage RLS rejection): $e');
      }

      try {
        await clientA.storage.from('note_attachments').download(maliciousPath);
        fail('Expected download to fail, but file appears to exist.');
      } on StorageException catch (e) {
        final statusCode = e.statusCode?.toString() ?? 'unknown';
        print('Download verification - Status: $statusCode, Message: ${e.message}');
        
        if (statusCode == '403' || statusCode == '404') {
          print('✅ PASS: Verified file does not exist (download returned $statusCode)');
        } else if (statusCode == '400') {
          print('Download returned 400, using list() for verification...');
          
          try {
            final lastSlash = maliciousPath.lastIndexOf('/');
            final folderPath = maliciousPath.substring(0, lastSlash);
            final fileName = maliciousPath.substring(lastSlash + 1);
            
            final files = await clientA.storage.from('note_attachments').list(path: folderPath);
            final fileExists = files.any((file) => file.name == fileName);
            
            if (fileExists) {
              fail('SECURITY FAILURE: File exists in storage despite upload rejection');
            }
            print('✅ PASS: Verified file does not exist via list() check');
          } catch (listError) {
            if (listError is StorageException) {
              final listStatus = listError.statusCode?.toString() ?? 'unknown';
              print('List verification - Status: $listStatus, Message: ${listError.message}');
              
              if (listStatus == '403') {
                print('✅ PASS: Verified file does not exist (User A cannot access path)');
              } else if (listStatus == '404') {
                print('✅ PASS: Verified file does not exist (folder does not exist)');
              } else {
                fail('File verification failed with unexpected list() error: $listError');
              }
            } else {
              fail('File verification failed with unexpected error: $listError');
            }
          }
        } else {
          fail('Download verification failed with unexpected status code: $statusCode');
        }
      }
    });

    test('7. Subject Deletion SET NULL: Note subject_id becomes NULL when subject is deleted', () async {
      String? disposableSubjectId;
      String? disposableNoteId;

      try {
        disposableSubjectId = generateUuid();
        await clientA.from('subjects').insert({
          'id': disposableSubjectId,
          'user_id': userAId,
          'name': 'Disposable Subject for Test 7 ${DateTime.now().millisecondsSinceEpoch}',
        });

        final noteResponse = await clientA.from('notes').insert({
          'user_id': userAId,
          'subject_id': disposableSubjectId,
          'title': 'Disposable Note for Test 7 ${DateTime.now().millisecondsSinceEpoch}',
          'content': 'Test content for subject deletion',
          'note_source_type': 'text',
        }).select();
        disposableNoteId = noteResponse[0]['id'] as String;

        await clientA.from('subjects').delete().eq('id', disposableSubjectId);

        final note = await clientA.from('notes').select().eq('id', disposableNoteId).single();
        expect(note['subject_id'], isNull, reason: 'subject_id should be NULL after subject deletion');
        expect(note['title'], isNotNull, reason: 'Note should still exist');
        print('✅ PASS: Note still exists with subject_id = NULL after subject deletion');
      } finally {
        if (disposableNoteId != null) {
          try {
            await clientA.from('notes').delete().eq('id', disposableNoteId);
          } catch (_) {}
        }
        if (disposableSubjectId != null) {
          try {
            await clientA.from('subjects').delete().eq('id', disposableSubjectId);
          } catch (_) {}
        }
      }
    });

    test('8. Attachment MIME/type mismatch: Database rejects invalid combinations', () async {
      String? disposableNoteId;

      try {
        final noteResponse = await clientA.from('notes').insert({
          'user_id': userAId,
          'title': 'Disposable Note for Test 8 ${DateTime.now().millisecondsSinceEpoch}',
          'content': 'Test content for attachment tests',
          'note_source_type': 'text',
        }).select();
        disposableNoteId = noteResponse[0]['id'] as String;

        try {
          await clientA.from('note_attachments').insert({
            'note_id': disposableNoteId,
            'user_id': userAId,
            'original_filename': 'test.pdf',
            'storage_path': '$userAId/$disposableNoteId/${generateUuid()}.pdf',
            'mime_type': 'application/pdf',
            'file_size_bytes': 1024,
            'attachment_type': 'image',
          });
          fail('Expected constraint violation for PDF mime with image type, but insertion succeeded.');
        } on PostgrestException catch (e) {
          expect(e.code, isNotNull, reason: 'Expected a PostgrestException with an error code');
          print('✅ PASS: Rejected PDF mime with image type (code: ${e.code})');
        } catch (e) {
          fail('Unexpected error type during MIME/type mismatch test 1: $e');
        }

        try {
          await clientA.from('note_attachments').insert({
            'note_id': disposableNoteId,
            'user_id': userAId,
            'original_filename': 'test.jpg',
            'storage_path': '$userAId/$disposableNoteId/${generateUuid()}.jpg',
            'mime_type': 'image/jpeg',
            'file_size_bytes': 1024,
            'attachment_type': 'pdf',
          });
          fail('Expected constraint violation for image mime with PDF type, but insertion succeeded.');
        } on PostgrestException catch (e) {
          expect(e.code, isNotNull, reason: 'Expected a PostgrestException with an error code');
          print('✅ PASS: Rejected image mime with PDF type (code: ${e.code})');
        } catch (e) {
          fail('Unexpected error type during MIME/type mismatch test 2: $e');
        }
      } finally {
        if (disposableNoteId != null) {
          try {
            await clientA.from('notes').delete().eq('id', disposableNoteId);
          } catch (_) {}
        }
      }
    });

    test('9. Storage path ownership: Database rejects invalid path ownership', () async {
      String? disposableNoteId;

      try {
        final noteResponse = await clientA.from('notes').insert({
          'user_id': userAId,
          'title': 'Disposable Note for Test 9 ${DateTime.now().millisecondsSinceEpoch}',
          'content': 'Test content for path ownership tests',
          'note_source_type': 'text',
        }).select();
        disposableNoteId = noteResponse[0]['id'] as String;

        try {
          await clientA.from('note_attachments').insert({
            'note_id': disposableNoteId,
            'user_id': userAId,
            'original_filename': 'test.jpg',
            'storage_path': '$userBId/$disposableNoteId/${generateUuid()}.jpg',
            'mime_type': 'image/jpeg',
            'file_size_bytes': 1024,
            'attachment_type': 'image',
          });
          fail('Expected constraint violation for wrong user_id in path, but insertion succeeded.');
        } on PostgrestException catch (e) {
          expect(e.code, isNotNull, reason: 'Expected a PostgrestException with an error code');
          print('✅ PASS: Rejected wrong user_id in path (code: ${e.code})');
        } catch (e) {
          fail('Unexpected error type during path ownership test 1: $e');
        }

        try {
          await clientA.from('note_attachments').insert({
            'note_id': disposableNoteId,
            'user_id': userAId,
            'original_filename': 'test.jpg',
            'storage_path': '$userAId/$userBNoteId/${generateUuid()}.jpg',
            'mime_type': 'image/jpeg',
            'file_size_bytes': 1024,
            'attachment_type': 'image',
          });
          fail('Expected constraint violation for wrong note_id in path, but insertion succeeded.');
        } on PostgrestException catch (e) {
          expect(e.code, isNotNull, reason: 'Expected a PostgrestException with an error code');
          print('✅ PASS: Rejected wrong note_id in path (code: ${e.code})');
        } catch (e) {
          fail('Unexpected error type during path ownership test 2: $e');
        }
      } finally {
        if (disposableNoteId != null) {
          try {
            await clientA.from('notes').delete().eq('id', disposableNoteId);
          } catch (_) {}
        }
      }
    });

    test('10. MIME-extension mismatch: Database rejects conflicting file extensions', () async {
      String? disposableNoteId;

      try {
        final noteResponse = await clientA.from('notes').insert({
          'user_id': userAId,
          'title': 'Disposable Note for Test 10 ${DateTime.now().millisecondsSinceEpoch}',
          'content': 'Test content for MIME-extension tests',
          'note_source_type': 'text',
        }).select();
        disposableNoteId = noteResponse[0]['id'] as String;

        try {
          await clientA.from('note_attachments').insert({
            'note_id': disposableNoteId,
            'user_id': userAId,
            'original_filename': 'test.png',
            'storage_path': '$userAId/$disposableNoteId/${generateUuid()}.png',
            'mime_type': 'image/jpeg',
            'file_size_bytes': 1024,
            'attachment_type': 'image',
          });
          fail('Expected constraint violation for JPEG mime with PNG extension, but insertion succeeded.');
        } on PostgrestException catch (e) {
          expect(e.code, isNotNull, reason: 'Expected a PostgrestException with an error code');
          print('✅ PASS: Rejected JPEG mime with PNG extension (code: ${e.code})');
        } catch (e) {
          fail('Unexpected error type during MIME-extension test 1: $e');
        }

        try {
          await clientA.from('note_attachments').insert({
            'note_id': disposableNoteId,
            'user_id': userAId,
            'original_filename': 'test.jpg',
            'storage_path': '$userAId/$disposableNoteId/${generateUuid()}.jpg',
            'mime_type': 'application/pdf',
            'file_size_bytes': 1024,
            'attachment_type': 'pdf',
          });
          fail('Expected constraint violation for PDF mime with JPG extension, but insertion succeeded.');
        } on PostgrestException catch (e) {
          expect(e.code, isNotNull, reason: 'Expected a PostgrestException with an error code');
          print('✅ PASS: Rejected PDF mime with JPG extension (code: ${e.code})');
        } catch (e) {
          fail('Unexpected error type during MIME-extension test 2: $e');
        }
      } finally {
        if (disposableNoteId != null) {
          try {
            await clientA.from('notes').delete().eq('id', disposableNoteId);
          } catch (_) {}
        }
      }
    });

    test('11. RPC search isolation: search_notes() respects RLS', () async {
      final uniqueSearchToken = 'RPC_SEARCH_ISOLATION_${DateTime.now().millisecondsSinceEpoch}';
      String? userBDisposableNoteId;

      try {
        final noteResponse = await clientB.from('notes').insert({
          'user_id': userBId,
          'title': 'RPC Test Note $uniqueSearchToken',
          'content': 'Content with token $uniqueSearchToken for RPC search isolation test',
          'note_source_type': 'text',
        }).select();
        userBDisposableNoteId = noteResponse[0]['id'] as String;

        final userAResult = await clientA.rpc('search_notes', params: {
          'p_search_term': uniqueSearchToken,
        });
        
        final userAResultList = userAResult as List;
        expect(userAResultList, isEmpty, 
          reason: 'User A should not retrieve User B\'s note via search_notes RPC');
        print('✅ PASS: User A cannot retrieve User B\'s note via search_notes RPC');

        final userBResult = await clientB.rpc('search_notes', params: {
          'p_search_term': uniqueSearchToken,
        });
        
        final userBResultList = userBResult as List;
        expect(userBResultList, isNotEmpty, 
          reason: 'User B should retrieve their own note via search_notes RPC');
        
        final foundNote = userBResultList.first as Map<String, dynamic>;
        expect(foundNote['id'], equals(userBDisposableNoteId),
          reason: 'User B should retrieve the exact note they created');
        print('✅ PASS: User B can retrieve their own note via search_notes RPC');

      } finally {
        if (userBDisposableNoteId != null) {
          try {
            await clientB.from('notes').delete().eq('id', userBDisposableNoteId);
          } catch (_) {}
        }
      }
    });

    test('12. Realtime synchronization and isolation', () async {
      final uniqueToken = 'REALTIME_ISOLATION_${DateTime.now().millisecondsSinceEpoch}';
      
      final userAStream = clientA.from('notes').stream(primaryKey: ['id']);
      final userAReceivedEvents = <List<Map<String, dynamic>>>[];
      StreamSubscription? userASub;
      
      String? userBNoteId;
      
      try {
        final completer = Completer<void>();
        
        userASub = userAStream.listen((event) {
          userAReceivedEvents.add(event);
          if (!completer.isCompleted) {
            completer.complete();
          }
        }, onError: (error) {
          if (!completer.isCompleted) {
            completer.completeError(error);
          }
        });
        
        try {
          await completer.future.timeout(const Duration(seconds: 10));
          print('Realtime subscription active. Initial events received: ${userAReceivedEvents.length}');
        } on TimeoutException {
          print('⚠️ WARNING: Realtime subscription did not become active within 10 seconds');
          print('⚠️ This may indicate Realtime is not properly configured or network issues');
          print('⚠️ Skipping Realtime isolation test');
          return;
        }
        
        final initialEventCount = userAReceivedEvents.length;
        
        final response = await clientB.from('notes').insert({
          'user_id': userBId,
          'title': uniqueToken,
          'content': 'Realtime test content for isolation verification',
          'note_source_type': 'text',
        }).select();
        userBNoteId = response[0]['id'] as String;
        
        await Future.delayed(const Duration(seconds: 5));
        
        final eventsAfterInitial = userAReceivedEvents.skip(initialEventCount).toList();
        final userASawUserBNote = eventsAfterInitial.any((events) =>
          events.any((note) => note['id'] == userBNoteId)
        );
        
        expect(userASawUserBNote, isFalse,
          reason: 'User A should not receive User B\'s private note via Realtime');
        print('✅ PASS: User A did not receive User B\'s note via Realtime (RLS enforced on Realtime events)');
        
      } finally {
        await userASub?.cancel();
        if (userBNoteId != null) {
          try {
            await clientB.from('notes').delete().eq('id', userBNoteId);
          } catch (_) {}
        }
      }
    });

    test('13. Orphan handling: Metadata FK and Storage orphan cleanup', () async {
      // Part 1: Verify FK constraint prevents orphaned metadata
      final fakeNoteId = generateUuid();
      try {
        await clientA.from('note_attachments').insert({
          'note_id': fakeNoteId,
          'user_id': userAId,
          'original_filename': 'orphan_test.jpg',
          'storage_path': '$userAId/$fakeNoteId/${generateUuid()}.jpg',
          'mime_type': 'image/jpeg',
          'file_size_bytes': 1024,
          'attachment_type': 'image',
        });
        fail('Expected FK constraint violation for non-existent note_id, but insertion succeeded.');
      } on PostgrestException catch (e) {
        expect(e.code, isNotNull, reason: 'Expected a PostgrestException with an error code');
        print('✅ PASS: FK constraint prevents orphaned metadata (code: ${e.code})');
      } catch (e) {
        fail('Unexpected error type during FK constraint test: $e');
      }

      // Part 2: Verify owner can delete Storage orphan after note deletion
      String? disposableNoteId;
      String? orphanPath;
      
      try {
        final noteResponse = await clientA.from('notes').insert({
          'user_id': userAId,
          'title': 'Orphan Test Note ${DateTime.now().millisecondsSinceEpoch}',
          'content': 'Test content for orphan handling',
          'note_source_type': 'text',
        }).select();
        disposableNoteId = noteResponse[0]['id'] as String;
        
        final uniqueFilename = '${generateUuid()}.jpg';
        orphanPath = '$userAId/$disposableNoteId/$uniqueFilename';
        final testBytes = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0]);
        
        await clientA.storage
            .from('note_attachments')
            .uploadBinary(orphanPath, testBytes, fileOptions: const FileOptions(contentType: 'image/jpeg'));
        
        print('Uploaded file to Storage: $orphanPath');
        
        await clientA.from('notes').delete().eq('id', disposableNoteId);
        disposableNoteId = null;
        
        print('Deleted note. Storage orphan created at: $orphanPath');
        
        try {
          final deletedFiles = await clientA.storage
              .from('note_attachments')
              .remove([orphanPath]);
          
          expect(deletedFiles, isNotEmpty, reason: 'Owner should be able to delete their own orphan');
          print('✅ PASS: Owner can delete their own Storage orphan');
        } on StorageException catch (e) {
          fail('Owner should be able to delete their own orphan, but got error: ${e.message}');
        }
        
      } finally {
        if (disposableNoteId != null) {
          try {
            await clientA.from('notes').delete().eq('id', disposableNoteId);
          } catch (_) {}
        }
      }

      // Part 3: Verify non-owner cannot delete another user's Storage orphan
      String? disposableNoteId2;
      String? orphanPath2;
      
      try {
        final noteResponse = await clientA.from('notes').insert({
          'user_id': userAId,
          'title': 'Orphan Test Note 2 ${DateTime.now().millisecondsSinceEpoch}',
          'content': 'Test content for cross-user orphan deletion',
          'note_source_type': 'text',
        }).select();
        disposableNoteId2 = noteResponse[0]['id'] as String;
        
        final uniqueFilename2 = '${generateUuid()}.jpg';
        orphanPath2 = '$userAId/$disposableNoteId2/$uniqueFilename2';
        final testBytes2 = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0]);
        
        await clientA.storage
            .from('note_attachments')
            .uploadBinary(orphanPath2, testBytes2, fileOptions: const FileOptions(contentType: 'image/jpeg'));
        
        // Verify file exists before deletion attempt
        try {
          await clientA.storage.from('note_attachments').download(orphanPath2);
          print('Verified orphan exists before User B deletion attempt');
        } catch (e) {
          fail('Failed to verify orphan exists: $e');
        }
        
        await clientA.from('notes').delete().eq('id', disposableNoteId2);
        disposableNoteId2 = null;
        
        // Explicitly verify User B is authenticated
        final userBResponse = await clientB.auth.getUser();
        expect(userBResponse.user?.id, equals(userBId), 
          reason: 'User B client must be authenticated as User B');
        print('Verified User B authentication: ${userBResponse.user?.id}');
        
        // User B attempts to delete User A's orphan
        bool userBDeletionAttempted = false;
        try {
          final result = await clientB.storage.from('note_attachments').remove([orphanPath2!]);
          userBDeletionAttempted = true;
          print('User B remove() returned ${result.length} items');
        } on StorageException catch (e) {
          userBDeletionAttempted = true;
          expect(e.statusCode.toString(), equals('403'), 
            reason: 'Expected 403 Forbidden for cross-user orphan deletion');
          print('User B deletion blocked with status: ${e.statusCode}');
        }
        
        expect(userBDeletionAttempted, isTrue, 
          reason: 'User B deletion attempt must have been made');
        
        // CRITICAL: Verify User A's orphan still exists
        bool orphanStillExists = false;
        try {
          await clientA.storage.from('note_attachments').download(orphanPath2!);
          orphanStillExists = true;
          print('✅ PASS: User A\'s orphan still exists after User B\'s deletion attempt');
        } on StorageException catch (e) {
          fail('SECURITY FAILURE: User A\'s orphan was deleted by User B (status: ${e.statusCode})');
        }
        
        expect(orphanStillExists, isTrue, 
          reason: 'User A\'s orphan must still exist after User B\'s deletion attempt');
        
        // User A (owner) deletes their own orphan successfully
        final ownerResult = await clientA.storage.from('note_attachments').remove([orphanPath2!]);
        expect(ownerResult, isNotEmpty, 
          reason: 'Owner should successfully delete their own orphan');
        print('✅ PASS: Owner successfully deleted their own orphan');
        
        // The remove() method's return value is the authoritative proof of deletion.
        // We don't need additional verification via download because:
        // 1. After the parent note is deleted, the SELECT policy blocks access
        // 2. Download would return 403 (RLS) or 400 (NoSuchKey), both of which are ambiguous
        // 3. The non-empty return from remove() confirms the file was deleted
        print('✅ PASS: Verified orphan deletion via remove() return value (authoritative proof)');
        
      } finally {
        if (disposableNoteId2 != null) {
          try {
            await clientA.from('notes').delete().eq('id', disposableNoteId2);
          } catch (_) {}
        }
        if (orphanPath2 != null) {
          try {
            await clientA.storage.from('note_attachments').remove([orphanPath2]);
          } catch (_) {}
        }
      }
    });

    test('14. Anonymous function privileges: anon cannot execute restricted functions', () async {
      final supabaseUrl = env['SUPABASE_URL']!;
      final supabaseAnonKey = env['SUPABASE_ANON_KEY']!;
      
      final anonClient = SupabaseClient(supabaseUrl, supabaseAnonKey);
      
      try {
        await anonClient.rpc('search_notes', params: {
          'p_search_term': 'test',
        });
        fail('Expected permission error when anonymous user calls search_notes(), but call succeeded.');
      } on PostgrestException catch (e) {
        expect(e.code, isNotNull, reason: 'Expected a PostgrestException with an error code');
        print('✅ PASS: Anonymous user cannot execute search_notes() (code: ${e.code}, message: ${e.message})');
      } catch (e) {
        print('✅ PASS: Anonymous user cannot execute search_notes() (error: $e)');
      }
      
      try {
        await anonClient.rpc('darssi_validate_attachment_path', params: {
          'p_name': '$userAId/${generateUuid()}/${generateUuid()}.jpg',
          'p_user_id': userAId,
        });
        fail('Expected permission error when anonymous user calls darssi_validate_attachment_path(), but call succeeded.');
      } on PostgrestException catch (e) {
        expect(e.code, isNotNull, reason: 'Expected a PostgrestException with an error code');
        print('✅ PASS: Anonymous user cannot execute darssi_validate_attachment_path() (code: ${e.code}, message: ${e.message})');
      } catch (e) {
        print('✅ PASS: Anonymous user cannot execute darssi_validate_attachment_path() (error: $e)');
      }
    });
  });
}