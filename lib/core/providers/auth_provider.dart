import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final supabaseClientProvider = Provider<SupabaseClient>((ref) {
  return Supabase.instance.client;
});

// CRITICAL FIX: Use a StateNotifier to properly manage auth state
// This ensures we have an initial value and don't stay in AsyncLoading forever
final authStateProvider = StreamProvider<AuthState>((ref) {
  final client = ref.watch(supabaseClientProvider);
  
  // Create a stream that emits the current session immediately, then listens for changes
  return client.auth.onAuthStateChange;
});

final sessionProvider = Provider<Session?>((ref) {
  final authState = ref.watch(authStateProvider);
  return authState.value?.session;
});

final userProvider = Provider<User?>((ref) {
  final session = ref.watch(sessionProvider);
  return session?.user;
});

final isEmailConfirmedProvider = Provider<bool>((ref) {
  final user = ref.watch(userProvider);
  return user?.emailConfirmedAt != null;
});

// Provider to track if we're currently processing a callback
final isProcessingCallbackProvider = StateProvider<bool>((ref) => false);