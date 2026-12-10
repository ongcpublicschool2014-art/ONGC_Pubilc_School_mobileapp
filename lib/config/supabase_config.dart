/// Supabase configuration
class SupabaseConfig {
  SupabaseConfig._();

  /// Supabase project URL -- the SCHOOL project (xjdvrrcmvyjocxynmhql), the
  /// same one the FIT School desktop build uses. A test run can point at the
  /// school's test project instead, without changing this file:
  ///   flutter run --dart-define=SUPABASE_URL=https://<ref>.supabase.co --dart-define=SUPABASE_ANON_KEY=<anon key>
  static const String url = String.fromEnvironment('SUPABASE_URL',
      defaultValue: 'https://xjdvrrcmvyjocxynmhql.supabase.co');

  /// Supabase anonymous key (of the same project as [url])
  static const String anonKey = String.fromEnvironment('SUPABASE_ANON_KEY',
      defaultValue: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InhqZHZycmNtdnlqb2N4eW5taHFsIiwicm9sZSI6ImFub24iLCJpYXQiOjE3Nzk5NDg5MjUsImV4cCI6MjA5NTUyNDkyNX0.P1wWT1owyJztt5dHC0BpOHYtlQWXrf8MC7Iih3Nj3Bg');

  /// Supabase service role key (for server-side operations only)
  /// Never expose this in client-side code
  static const String serviceRoleKey = '';
}
