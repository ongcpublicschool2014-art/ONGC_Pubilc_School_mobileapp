/// The Supabase project the crew app talks to: the school's live project
/// (esgguehqlymultdyccae), which has the transport module.
///
/// The key is the project's publishable key (safe in an app, like the parent
/// app's anon key); the crew functions check the crew session themselves.
/// A build for another project passes
///   --dart-define=SUPABASE_URL=https://xxxx.supabase.co --dart-define=SUPABASE_KEY=...
class SupabaseConfig {
  SupabaseConfig._();

  static const String url = String.fromEnvironment('SUPABASE_URL', defaultValue: 'https://esgguehqlymultdyccae.supabase.co');

  static const String anonKey =
      String.fromEnvironment('SUPABASE_KEY', defaultValue: 'sb_publishable_QU4HJOAwYRiBhDUIbBJ3VA_byAaPxlw');
}
