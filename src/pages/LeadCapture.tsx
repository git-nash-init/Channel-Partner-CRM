import React, { useCallback, useEffect, useState } from 'react';
import { supabase } from '../services/supabaseClient';
import { PageHeader, Card, Field, Hint, inputCls, btnPrimary, btnGhost } from '../components/ui/Glass';
import { Zap, Share2, MessageSquareText, Trash2, Plus, Copy, Loader2, Check } from 'lucide-react';

interface Rule { id: string; name: string; source: string | null; project_id: string | null; member_ids: string[]; last_index: number; is_active: boolean }
interface MetaForm { id: string; page_id: string; form_id: string; form_name: string | null; project_id: string; is_active: boolean }
interface Automation { key: string; title: string; description: string | null; body: string; is_enabled: boolean }
interface MetaEvent { id: string; leadgen_id: string | null; status: string; error: string | null; created_at: string }

const WEBHOOK_URL = `${(import.meta.env.VITE_SUPABASE_URL || '').replace(/\/$/, '')}/functions/v1/meta-lead-webhook`;

export const LeadCapture: React.FC = () => {
  const [rules, setRules] = useState<Rule[]>([]);
  const [forms, setForms] = useState<MetaForm[]>([]);
  const [autos, setAutos] = useState<Automation[]>([]);
  const [events, setEvents] = useState<MetaEvent[]>([]);
  const [projects, setProjects] = useState<{ id: string; project_name: string }[]>([]);
  const [people, setPeople] = useState<{ id: string; full_name: string }[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');
  const [copied, setCopied] = useState(false);
  const [savedKey, setSavedKey] = useState('');

  const [newForm, setNewForm] = useState({ page_id: '', form_id: '', form_name: '', project_id: '' });
  const [newRule, setNewRule] = useState<{ name: string; source: string; project_id: string; member_ids: string[] }>({ name: '', source: 'Meta Ads', project_id: '', member_ids: [] });

  const load = useCallback(async () => {
    const [r, f, a, e, p, u] = await Promise.all([
      supabase.from('lead_distribution_rules').select('*').order('created_at'),
      supabase.from('meta_lead_forms').select('*').order('created_at'),
      supabase.from('message_automations').select('*').order('key'),
      supabase.from('meta_lead_events').select('id, leadgen_id, status, error, created_at').order('created_at', { ascending: false }).limit(8),
      supabase.from('projects').select('id, project_name').order('project_name'),
      supabase.from('user_profiles').select('id, full_name').eq('status', 'active').order('full_name'),
    ]);
    const err = r.error || f.error || a.error || p.error || u.error;
    if (err) setError(err.message);
    setRules(r.data || []); setForms(f.data || []); setAutos(a.data || []); setEvents(e.data || []); setProjects(p.data || []); setPeople(u.data || []);
    setLoading(false);
  }, []);
  useEffect(() => { load(); }, [load]);

  const run = async (q: PromiseLike<{ error: { message: string } | null }>) => {
    setError('');
    const { error } = await q;
    if (error) setError(error.message); else load();
  };

  const addForm = () => {
    if (!newForm.form_id.trim() || !newForm.page_id.trim() || !newForm.project_id) { setError('Page ID, form ID and project are all required.'); return; }
    run(supabase.from('meta_lead_forms').insert({ ...newForm, page_id: newForm.page_id.trim(), form_id: newForm.form_id.trim(), form_name: newForm.form_name || null }));
    setNewForm({ page_id: '', form_id: '', form_name: '', project_id: '' });
  };
  const addRule = () => {
    if (!newRule.name.trim() || newRule.member_ids.length === 0) { setError('Name the rule and pick at least one person.'); return; }
    run(supabase.from('lead_distribution_rules').insert({ name: newRule.name.trim(), source: newRule.source || null, project_id: newRule.project_id || null, member_ids: newRule.member_ids }));
    setNewRule({ name: '', source: 'Meta Ads', project_id: '', member_ids: [] });
  };
  const saveAuto = async (a: Automation) => {
    setError('');
    const { error } = await supabase.from('message_automations').update({ body: a.body, is_enabled: a.is_enabled, updated_at: new Date().toISOString() }).eq('key', a.key);
    if (error) setError(error.message); else { setSavedKey(a.key); setTimeout(() => setSavedKey(''), 1800); }
  };

  const projName = (id: string | null) => projects.find(p => p.id === id)?.project_name || 'Any project';
  const personName = (id: string) => people.find(p => p.id === id)?.full_name || 'Unknown';

  if (loading) return <div className="flex justify-center py-16"><Loader2 className="h-6 w-6 animate-spin text-indigo-600" /></div>;

  return (
    <div className="space-y-5">
      <PageHeader title="Lead Capture" subtitle="Leads from Meta ads arrive on their own, are shared out in turn, and get a WhatsApp greeting within seconds." />
      {error && <div className="bg-rose-50 border border-rose-200 text-rose-800 text-sm rounded-xl px-4 py-3">{error}</div>}

      <Card title="1 · Meta lead forms" icon={<Zap className="h-4 w-4 text-indigo-600" />}>
        <Hint id="meta-setup">
          In your Meta developer app, add the Webhooks product, subscribe your Page to the <b>leadgen</b> field and paste the callback URL below. The verify token and Page access token are stored as Supabase secrets, never in this screen.
        </Hint>
        <div className="flex items-center gap-2 mt-3">
          <code className="flex-1 text-xs glass rounded-xl px-3 py-2 overflow-x-auto whitespace-nowrap">{WEBHOOK_URL}</code>
          <button className={btnGhost} onClick={() => { navigator.clipboard?.writeText(WEBHOOK_URL); setCopied(true); setTimeout(() => setCopied(false), 1500); }}>{copied ? <Check className="h-4 w-4 text-emerald-600" /> : <Copy className="h-4 w-4" />} {copied ? 'Copied' : 'Copy'}</button>
        </div>
        <div className="mt-4 space-y-2">
          {forms.length === 0 && <p className="text-sm text-slate-500">No forms mapped yet. Leads from an unmapped form are logged but not turned into leads.</p>}
          {forms.map(f => (
            <div key={f.id} className="glass rounded-xl px-3 py-2 flex flex-wrap items-center gap-3 text-sm">
              <span className="font-semibold text-slate-800">{f.form_name || f.form_id}</span>
              <span className="text-xs text-slate-500">Form {f.form_id} · Page {f.page_id}</span>
              <span className="text-xs font-semibold text-indigo-700">→ {projName(f.project_id)}</span>
              <label className="ml-auto flex items-center gap-1.5 text-xs"><input type="checkbox" checked={f.is_active} onChange={e => run(supabase.from('meta_lead_forms').update({ is_active: e.target.checked }).eq('id', f.id))} /> Active</label>
              <button aria-label="Remove form" onClick={() => run(supabase.from('meta_lead_forms').delete().eq('id', f.id))} className="text-rose-600"><Trash2 className="h-4 w-4" /></button>
            </div>
          ))}
        </div>
        <div className="grid sm:grid-cols-5 gap-2 mt-4 items-end">
          <Field label="Page ID"><input className={inputCls} value={newForm.page_id} onChange={e => setNewForm({ ...newForm, page_id: e.target.value })} /></Field>
          <Field label="Form ID"><input className={inputCls} value={newForm.form_id} onChange={e => setNewForm({ ...newForm, form_id: e.target.value })} /></Field>
          <Field label="Label"><input className={inputCls} value={newForm.form_name} onChange={e => setNewForm({ ...newForm, form_name: e.target.value })} placeholder="Optional" /></Field>
          <Field label="Goes to project"><select className={inputCls} value={newForm.project_id} onChange={e => setNewForm({ ...newForm, project_id: e.target.value })}><option value="">Choose</option>{projects.map(p => <option key={p.id} value={p.id}>{p.project_name}</option>)}</select></Field>
          <button className={btnPrimary} onClick={addForm}><Plus className="h-4 w-4" /> Map form</button>
        </div>
        {events.length > 0 && (
          <div className="mt-4">
            <p className="text-xs font-semibold text-slate-500 uppercase mb-1">Recent deliveries from Meta</p>
            {events.map(ev => (
              <p key={ev.id} className="text-xs text-slate-600 py-0.5">
                {new Date(ev.created_at).toLocaleString('en-IN')} · <span className={ev.status === 'created' ? 'text-emerald-700 font-semibold' : ev.status === 'failed' ? 'text-rose-700 font-semibold' : 'font-semibold'}>{ev.status}</span>{ev.error ? ` · ${ev.error}` : ''}
              </p>
            ))}
          </div>
        )}
      </Card>

      <Card title="2 · Share leads in turn" icon={<Share2 className="h-4 w-4 text-indigo-600" />}>
        <p className="text-sm text-slate-600 -mt-2 mb-3">A new lead with no owner goes to the next person in the matching rule: first person, second, third, then back to the first. The most specific rule wins.</p>
        <div className="space-y-2">
          {rules.length === 0 && <p className="text-sm text-slate-500">No rules yet. Without one, new leads stay unassigned.</p>}
          {rules.map(r => (
            <div key={r.id} className="glass rounded-xl px-3 py-2 text-sm">
              <div className="flex flex-wrap items-center gap-3">
                <span className="font-semibold text-slate-800">{r.name}</span>
                <span className="text-xs text-slate-500">{r.source || 'Any source'} · {projName(r.project_id)}</span>
                <label className="ml-auto flex items-center gap-1.5 text-xs"><input type="checkbox" checked={r.is_active} onChange={e => run(supabase.from('lead_distribution_rules').update({ is_active: e.target.checked }).eq('id', r.id))} /> Active</label>
                <button aria-label="Remove rule" onClick={() => run(supabase.from('lead_distribution_rules').delete().eq('id', r.id))} className="text-rose-600"><Trash2 className="h-4 w-4" /></button>
              </div>
              <div className="flex flex-wrap gap-1.5 mt-2">
                {r.member_ids.map((m, i) => (
                  <span key={m} className={`px-2 py-0.5 rounded-full text-xs font-semibold ${(r.last_index % r.member_ids.length) === i ? 'bg-emerald-50 text-emerald-800' : 'bg-slate-100 text-slate-700'}`}>{personName(m)}{(r.last_index % r.member_ids.length) === i ? ' · next' : ''}</span>
                ))}
              </div>
            </div>
          ))}
        </div>
        <div className="grid sm:grid-cols-4 gap-2 mt-4 items-end">
          <Field label="Rule name"><input className={inputCls} value={newRule.name} onChange={e => setNewRule({ ...newRule, name: e.target.value })} placeholder="e.g. Meta leads team" /></Field>
          <Field label="Lead source"><select className={inputCls} value={newRule.source} onChange={e => setNewRule({ ...newRule, source: e.target.value })}><option value="">Any source</option><option>Meta Ads</option><option>Website</option><option>Walk-in</option><option>Reference</option></select></Field>
          <Field label="Project"><select className={inputCls} value={newRule.project_id} onChange={e => setNewRule({ ...newRule, project_id: e.target.value })}><option value="">Any project</option>{projects.map(p => <option key={p.id} value={p.id}>{p.project_name}</option>)}</select></Field>
          <button className={btnPrimary} onClick={addRule}><Plus className="h-4 w-4" /> Add rule</button>
        </div>
        <div className="flex flex-wrap gap-2 mt-3">
          {people.map(p => (
            <button type="button" key={p.id} onClick={() => setNewRule(r => ({ ...r, member_ids: r.member_ids.includes(p.id) ? r.member_ids.filter(x => x !== p.id) : [...r.member_ids, p.id] }))} className={`px-3 py-1.5 rounded-full text-xs font-semibold ${newRule.member_ids.includes(p.id) ? 'bg-indigo-600 text-white' : 'glass-btn-ghost text-slate-700'}`}>{p.full_name}</button>
          ))}
        </div>
      </Card>

      <Card title="3 · Automatic WhatsApp messages" icon={<MessageSquareText className="h-4 w-4 text-indigo-600" />}>
        <p className="text-sm text-slate-600 -mt-2 mb-3">Messages are sent from the firm's linked WhatsApp number (Preferences → WhatsApp). Words in double braces are filled in automatically.</p>
        <div className="space-y-4">
          {autos.map((a, i) => (
            <div key={a.key} className="glass rounded-xl p-3">
              <div className="flex items-center justify-between gap-3">
                <div><p className="font-semibold text-slate-800 text-sm">{a.title}</p><p className="text-xs text-slate-500">{a.description}</p></div>
                <label className="flex items-center gap-1.5 text-xs font-semibold"><input type="checkbox" checked={a.is_enabled} onChange={e => setAutos(arr => arr.map((x, j) => j === i ? { ...x, is_enabled: e.target.checked } : x))} /> On</label>
              </div>
              <textarea className={`${inputCls} mt-2`} rows={4} value={a.body} onChange={e => setAutos(arr => arr.map((x, j) => j === i ? { ...x, body: e.target.value } : x))} />
              <button className={`${btnPrimary} mt-2`} onClick={() => saveAuto(a)}>{savedKey === a.key ? <><Check className="h-4 w-4" /> Saved</> : 'Save message'}</button>
            </div>
          ))}
        </div>
      </Card>
    </div>
  );
};
