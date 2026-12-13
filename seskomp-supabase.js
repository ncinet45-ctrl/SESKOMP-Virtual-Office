/* ============================================================================
 * SESKOMP VIRTUAL OFFICE — Modul Sambungan Supabase Online Penuh
 * Projek: SESKOMP Intergrated VO (igqhtnqbbeskbzksrtkj)
 * ============================================================================ */

(function () {
  const SUPABASE_URL = 'https://igqhtnqbbeskbzksrtkj.supabase.co';
  const SUPABASE_PUBLISHABLE_KEY = 'sb_publishable_GfqjAgYGrwaq9k1kRGeCHg_hyQ3Lfqp';

  let client = null;
  if (window.supabase && typeof window.supabase.createClient === 'function') {
    client = window.supabase.createClient(SUPABASE_URL, SUPABASE_PUBLISHABLE_KEY, {
      auth: {
        persistSession: true,
        autoRefreshToken: true
      }
    });
  }

  window.seskompSupabase = client;
  window.SESKOMP_SUPABASE_META = {
    url: SUPABASE_URL,
    publishableKey: SUPABASE_PUBLISHABLE_KEY,
    isReady: Boolean(client)
  };

  window.seskompCloudSync = {
    async upsert(table, row) {
      if (!client || !navigator.onLine) {
        return { ok: false, offline: true, error: 'Offline atau klien Supabase belum sedia' };
      }
      try {
        const { data, error } = await client
          .from(table)
          .upsert(row, { onConflict: 'id' })
          .select();
        if (error) return { ok: false, offline: false, error: error.message };
        return { ok: true, offline: false, data };
      } catch (err) {
        return { ok: false, offline: true, error: err && err.message ? err.message : String(err) };
      }
    },

    async remove(table, id) {
      if (!client || !navigator.onLine) {
        return { ok: false, offline: true, error: 'Offline atau klien Supabase belum sedia' };
      }
      try {
        const { error } = await client
          .from(table)
          .delete()
          .eq('id', id);
        if (error) return { ok: false, offline: false, error: error.message };
        return { ok: true, offline: false };
      } catch (err) {
        return { ok: false, offline: true, error: err && err.message ? err.message : String(err) };
      }
    },

    async fetchAll(table, orderCol = 'updated_at', ascending = false) {
      if (!client || !navigator.onLine) {
        return { ok: false, offline: true, data: [] };
      }
      try {
        const { data, error } = await client
          .from(table)
          .select('*')
          .order(orderCol, { ascending });
        if (error) return { ok: false, offline: false, data: [], error: error.message };
        return { ok: true, offline: false, data: data || [] };
      } catch (err) {
        return { ok: false, offline: true, data: [], error: err && err.message ? err.message : String(err) };
      }
    }
  };
})();