import React, { useCallback, useEffect, useMemo, useState } from 'react';
import { supabase } from '../services/supabaseClient';
import { useAuth } from '../hooks/useAuth';
import { isAdminLevel } from '../utils/permissions';
import { PageHeader, Card, Stat, Field, Hint, Modal, inputCls, btnPrimary, btnGhost } from '../components/ui/Glass';
import { Phone, MessageCircle, SkipForward, Plus, ListChecks, Loader2, PhoneForwarded } from 'lucide-react';

interface DialerList { id: string; name: string; status: string; project_id: string | null; created_at: string }
interface QueueItem {
  id: string; attempts: number;
  leads: { id: string; customer_name: string; mobile: string; lead_number: string; status: string; budget: string | null; configuration: string | null; notes: string | null; source: string | null; projects: { project_name: string } | null } | null;
}

/** Each outcome says what happens to the lead, so callers never set status by hand. */
const OUTCOMES: { key: string; label: string; leadStatus: string; tone: string; needsCallback?: boolean }[] = [
  { key: 'interested', label: 'Interested', leadStatus: 'interested', tone: 'bg-emerald-600 text-white' },
  { key: 'visit_planned', label: 'Visit planned', leadStatus: 'site_visit_planned', tone: 'bg-emerald-600 text-white', needsCallback: true },
  { key: 'call_back', label: 'Call back later', leadStatus: 'call_back_later', tone: 'bg-indigo-600 text-white', needsCallback: true },
  { key: 'ringing', label: 'Ringing / no answer', leadStatus: 'ringing', tone: 'bg-amber-500 text-white' },
  { key: 'switch_off', label: 'Switched off', leadStatus: 'switch_off', tone: 'bg-amber-500 text-white' },
  { key: 'not_reachable', label: 'Not reachable', leadStatus: 'not_reachable', tone: 'bg-amber-500 text-white' },
  { key: 'not_interested', label: 'Not interested', leadStatus: 'lost', tone: 'bg-rose-600 text-white' },
  { key: 'wrong_number', label: 'Wrong number', leadStatus: 'junk', tone: 'bg-rose-600 text-white' },
];

const digits = (m: string) => (m || '').replace(/\D/g, '');
const waNumber = (m: string) => { const d = digits(m); return d.length === 10 ? '91' + d : d; };

export const PowerDialer: React.FC = () => {
  const { user, role } = useAuth();
  const admin = isAdminLevel(role);
  const [lists, setLists] = useState<DialerList[]>([]);
  const [listId, setListId] = useState<string>('');
  const [item, setItem] = useState<QueueItem | null>(null);
  const [counts, setCounts] = useState({ pending: 0, done: 0, mine: 0 });
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState('');
  const [notes, setNotes] = useState('');
  const [callbackAt, setCallbackAt] = useState('');
  const [called, setCalled] = useState(false);
  const [showNew, setShowNew] = useState(false);

  const loadLists = useCallback(async () => {
    const { data, error } = await supabase.from('dialer_lists').select('*').eq('status', 'active').order('created_at', { ascending: false });
    if (error) { setError(error.message); setLoading(false); return; }
    setLists(data || []);
    setListId(prev => prev || data?.[0]?.id || '');
    setLoading(false);
  }, []);

  const loadNext = useCallback(async () => {
    if (!listId || !user?.id) { setItem(null); return; }
    setError('');
    const base = () => supabase.from('dialer_queue').select('id', { count: 'exact', head: true }).eq('list_id', listId);
    const [next, pending, done, mine] = await Promise.all([
      supabase.from('dialer_queue')
        .select('id, attempts, leads(id, customer_name, mobile, lead_number, status, budget, configuration, notes, source, projects(project_name))')
        .eq('list_id', listId).eq('status', 'pending').eq('assigned_to', user.id)
        .order('position', { ascending: true }).limit(1).maybeSingle(),
      base().eq('status', 'pending'),
      base().in('status', ['done', 'skipped']),
      base().eq('status', 'pending').eq('assigned_to', user.id),
    ]);
    if (next.error) setError(next.error.message);
    setItem((next.data as unknown as QueueItem) || null);
    setCounts({ pending: pending.count || 0, done: done.count || 0, mine: mine.count || 0 });
    setNotes(''); setCallbackAt(''); setCalled(false);
  }, [listId, user?.id]);

  useEffect(() => { loadLists(); }, [loadLists]);
  useEffect(() => { loadNext(); }, [loadNext]);

  const logCall = async (outcomeKey: string) => {
    if (!item) return;
    const o = OUTCOMES.find(x => x.key === outcomeKey);
    if (o?.needsCallback && !callbackAt) { setError('Pick a date and time for the callback first.'); return; }
    setSaving(true); setError('');
    const { error } = await supabase.rpc('dialer_log_call', {
      p_queue_id: item.id,
      p_outcome: outcomeKey,
      p_notes: notes.trim() || null,
      p_callback_at: callbackAt ? new Date(callbackAt).toISOString() : null,
      p_lead_status: o?.leadStatus || null,
    });
    setSaving(false);
    if (error) { setError(error.message); return; }
    loadNext();
  };

  const lead = item?.leads;
  const total = counts.pending + counts.done;
  const pct = total ? Math.round((counts.done / total) * 100) : 0;

  return (
    <div className="space-y-5">
      <PageHeader
        title="Power Dialer"
        subtitle="One lead on screen at a time. Call, pick the outcome, and the next lead loads by itself."
        actions={admin ? <button className={btnPrimary} onClick={() => setShowNew(true)}><Plus className="h-4 w-4" /> New call list</button> : undefined}
      />
      <Hint id="dialer-how">
        The Call button opens your phone's dialer (or your softphone on a computer). Calls are not placed by the CRM itself until a dialing service is connected; everything else, including outcomes, callbacks and call history, already works.
      </Hint>

      {error && <div className="bg-rose-50 border border-rose-200 text-rose-800 text-sm rounded-xl px-4 py-3">{error}</div>}

      {loading ? (
        <div className="flex justify-center py-16"><Loader2 className="h-6 w-6 animate-spin text-indigo-600" /></div>
      ) : lists.length === 0 ? (
        <Card>
          <div className="text-center py-10">
            <PhoneForwarded className="h-10 w-10 text-indigo-500 mx-auto" />
            <p className="mt-3 font-semibold text-slate-800">No call lists yet</p>
            <p className="text-sm text-slate-600 mt-1">{admin ? 'Create a list from your leads and split it across your callers.' : 'Ask your admin to create a call list and assign leads to you.'}</p>
            {admin && <button className={`${btnPrimary} mt-4`} onClick={() => setShowNew(true)}><Plus className="h-4 w-4" /> New call list</button>}
          </div>
        </Card>
      ) : (
        <>
          <div className="flex flex-wrap items-center gap-3">
            <select className={`${inputCls} max-w-xs`} value={listId} onChange={e => setListId(e.target.value)} aria-label="Call list">
              {lists.map(l => <option key={l.id} value={l.id}>{l.name}</option>)}
            </select>
            <div className="flex-1 min-w-[160px]">
              <div className="h-2 rounded-full bg-white/50 overflow-hidden">
                <div className="h-full rounded-full bg-gradient-to-r from-indigo-600 to-teal-400" style={{ width: `${pct}%` }} />
              </div>
              <p className="text-xs text-slate-600 mt-1">{counts.done.toLocaleString('en-IN')} of {total.toLocaleString('en-IN')} called ({pct}%)</p>
            </div>
          </div>

          <div className="grid grid-cols-3 gap-3">
            <Stat label="In my queue" value={counts.mine.toLocaleString('en-IN')} />
            <Stat label="Left in list" value={counts.pending.toLocaleString('en-IN')} tone="warn" />
            <Stat label="Completed" value={counts.done.toLocaleString('en-IN')} tone="good" />
          </div>

          {!lead ? (
            <Card>
              <div className="text-center py-10">
                <ListChecks className="h-10 w-10 text-emerald-600 mx-auto" />
                <p className="mt-3 font-semibold text-slate-800">Your queue is clear</p>
                <p className="text-sm text-slate-600 mt-1">Nothing is waiting for you in this list. Pick another list or check Callbacks.</p>
              </div>
            </Card>
          ) : (
            <div className="grid lg:grid-cols-5 gap-4">
              <Card className="lg:col-span-2">
                <p className="text-xs font-semibold text-slate-500">{lead.lead_number} · {lead.projects?.project_name || 'No project'}</p>
                <h3 className="text-2xl font-bold text-slate-900 mt-1">{lead.customer_name}</h3>
                <p className="text-xl font-semibold text-indigo-700 mt-1 tracking-wide">{lead.mobile}</p>
                <dl className="mt-4 grid grid-cols-2 gap-3 text-sm">
                  <div><dt className="text-xs text-slate-500">Status</dt><dd className="font-semibold capitalize">{lead.status.replace(/_/g, ' ')}</dd></div>
                  <div><dt className="text-xs text-slate-500">Source</dt><dd className="font-semibold">{lead.source || '—'}</dd></div>
                  <div><dt className="text-xs text-slate-500">Budget</dt><dd className="font-semibold">{lead.budget || '—'}</dd></div>
                  <div><dt className="text-xs text-slate-500">Looking for</dt><dd className="font-semibold">{lead.configuration || '—'}</dd></div>
                </dl>
                {lead.notes && <p className="mt-3 text-sm text-slate-600 glass rounded-xl p-3">{lead.notes}</p>}
                {item!.attempts > 0 && <p className="mt-3 text-xs text-amber-700 font-semibold">Tried {item!.attempts} time(s) before</p>}
                <div className="mt-5 grid grid-cols-2 gap-2">
                  <a href={`tel:${digits(lead.mobile)}`} onClick={() => setCalled(true)} className={`${btnPrimary} py-3 text-base`}><Phone className="h-5 w-5" /> Call</a>
                  <a href={`https://wa.me/${waNumber(lead.mobile)}`} target="_blank" rel="noreferrer" className={`${btnGhost} py-3 text-base`}><MessageCircle className="h-5 w-5 text-emerald-600" /> WhatsApp</a>
                </div>
              </Card>

              <Card className="lg:col-span-3" title="What happened on the call?">
                {!called && <p className="text-xs text-slate-500 -mt-2 mb-3">Press Call first, then record the result here.</p>}
                <div className="grid sm:grid-cols-2 gap-3">
                  <Field label="Remark" hint="Saved on the lead's history.">
                    <textarea className={inputCls} rows={3} value={notes} onChange={e => setNotes(e.target.value)} placeholder="What did the buyer say?" />
                  </Field>
                  <Field label="Callback / visit time" hint="Required for 'Call back later' and 'Visit planned'.">
                    <input type="datetime-local" className={inputCls} value={callbackAt} onChange={e => setCallbackAt(e.target.value)} />
                  </Field>
                </div>
                <div className="grid grid-cols-2 sm:grid-cols-4 gap-2 mt-4">
                  {OUTCOMES.map(o => (
                    <button key={o.key} disabled={saving} onClick={() => logCall(o.key)} className={`${o.tone} px-3 py-2.5 rounded-xl text-sm font-semibold disabled:opacity-50`}>{o.label}</button>
                  ))}
                </div>
                <button disabled={saving} onClick={() => logCall('skipped')} className={`${btnGhost} mt-3`}><SkipForward className="h-4 w-4" /> Skip this lead</button>
              </Card>
            </div>
          )}
        </>
      )}

      {showNew && <NewListModal onClose={() => setShowNew(false)} onDone={(id) => { setShowNew(false); setListId(id); loadLists(); }} />}
    </div>
  );
};

const STATUS_CHOICES = ['new', 'contacted', 'interested', 'call_back_later', 'ringing', 'not_reachable', 'switch_off', 'exploring'];

const NewListModal: React.FC<{ onClose: () => void; onDone: (id: string) => void }> = ({ onClose, onDone }) => {
  const [name, setName] = useState('');
  const [projects, setProjects] = useState<{ id: string; project_name: string }[]>([]);
  const [people, setPeople] = useState<{ id: string; full_name: string }[]>([]);
  const [uploads, setUploads] = useState<{ id: string; file_name: string }[]>([]);
  const [projectId, setProjectId] = useState('');
  const [uploadId, setUploadId] = useState('');
  const [callers, setCallers] = useState<string[]>([]);
  const [statuses, setStatuses] = useState<string[]>(['new']);
  const [limit, setLimit] = useState(5000);
  const [busy, setBusy] = useState(false);
  const [msg, setMsg] = useState('');

  useEffect(() => {
    supabase.from('projects').select('id, project_name').order('project_name').then(({ data }) => setProjects(data || []));
    supabase.from('user_profiles').select('id, full_name').eq('status', 'active').order('full_name').then(({ data }) => setPeople(data || []));
    supabase.from('bulk_lead_uploads').select('id, file_name').order('created_at', { ascending: false }).limit(30).then(({ data }) => setUploads(data || []));
  }, []);

  const toggle = (arr: string[], v: string) => (arr.includes(v) ? arr.filter(x => x !== v) : [...arr, v]);
  const perCaller = useMemo(() => (callers.length ? Math.ceil(limit / callers.length) : 0), [limit, callers]);

  const create = async () => {
    if (!name.trim()) { setMsg('Give the list a name.'); return; }
    if (callers.length === 0) { setMsg('Pick at least one caller.'); return; }
    setBusy(true); setMsg('');
    const { data: list, error } = await supabase.from('dialer_lists').insert({ name: name.trim(), project_id: projectId || null }).select('id').single();
    if (error || !list) { setBusy(false); setMsg(error?.message || 'Could not create the list.'); return; }
    const { data: n, error: e2 } = await supabase.rpc('dialer_enqueue', {
      p_list_id: list.id, p_callers: callers, p_project_id: projectId || null,
      p_statuses: statuses.length ? statuses : null, p_bulk_upload_id: uploadId || null, p_limit: limit,
    });
    setBusy(false);
    if (e2) { setMsg(e2.message); return; }
    if (!n) { setMsg('The list was created but no leads matched these filters.'); return; }
    onDone(list.id);
  };

  return (
    <Modal title="New call list" onClose={onClose} wide>
      <div className="grid sm:grid-cols-2 gap-3">
        <Field label="List name" className="sm:col-span-2"><input className={inputCls} value={name} onChange={e => setName(e.target.value)} placeholder="e.g. March Meta leads" /></Field>
        <Field label="Project"><select className={inputCls} value={projectId} onChange={e => setProjectId(e.target.value)}><option value="">All projects</option>{projects.map(p => <option key={p.id} value={p.id}>{p.project_name}</option>)}</select></Field>
        <Field label="From an import" hint="Optional: only leads from one uploaded sheet."><select className={inputCls} value={uploadId} onChange={e => setUploadId(e.target.value)}><option value="">Any</option>{uploads.map(u => <option key={u.id} value={u.id}>{u.file_name}</option>)}</select></Field>
        <Field label="Lead statuses to include" className="sm:col-span-2">
          <div className="flex flex-wrap gap-2">
            {STATUS_CHOICES.map(s => (
              <button type="button" key={s} onClick={() => setStatuses(toggle(statuses, s))} className={`px-3 py-1.5 rounded-full text-xs font-semibold capitalize ${statuses.includes(s) ? 'bg-indigo-600 text-white' : 'glass-btn-ghost text-slate-700'}`}>{s.replace(/_/g, ' ')}</button>
            ))}
          </div>
        </Field>
        <Field label="Callers" hint="Leads are split evenly between them." className="sm:col-span-2">
          <div className="flex flex-wrap gap-2 max-h-32 overflow-y-auto">
            {people.map(p => (
              <button type="button" key={p.id} onClick={() => setCallers(toggle(callers, p.id))} className={`px-3 py-1.5 rounded-full text-xs font-semibold ${callers.includes(p.id) ? 'bg-indigo-600 text-white' : 'glass-btn-ghost text-slate-700'}`}>{p.full_name}</button>
            ))}
          </div>
        </Field>
        <Field label="Maximum leads" hint={callers.length ? `About ${perCaller.toLocaleString('en-IN')} per caller.` : 'Up to 20,000 per list.'}>
          <input type="number" min={1} max={20000} className={inputCls} value={limit} onChange={e => setLimit(Math.max(1, Math.min(20000, Number(e.target.value) || 1)))} />
        </Field>
      </div>
      {msg && <p className="text-sm text-rose-700 mt-3">{msg}</p>}
      <div className="flex justify-end gap-2 mt-5">
        <button className={btnGhost} onClick={onClose}>Cancel</button>
        <button className={btnPrimary} disabled={busy} onClick={create}>{busy ? <Loader2 className="h-4 w-4 animate-spin" /> : <Plus className="h-4 w-4" />} Build list</button>
      </div>
    </Modal>
  );
};
