import React, { useCallback, useEffect, useMemo, useState } from 'react';
import { supabase } from '../services/supabaseClient';
import { useAuth } from '../hooks/useAuth';
import { isAdminLevel } from '../utils/permissions';
import { exportRowsToExcel } from '../utils/exportExcel';
import { PageHeader, Card, Stat, Field, Hint, Modal, inputCls, btnPrimary, btnGhost, inr } from '../components/ui/Glass';
import { Building, Plus, Receipt, Loader2, Download, Pencil } from 'lucide-react';

interface Developer {
  id: string; name: string; contact_person: string | null; phone: string | null; email: string | null; city: string | null;
  rera_number: string | null; empanelment_code: string | null; agreement_valid_until: string | null;
  default_brokerage_pct: number; payout_terms: string | null; lead_validity_days: number; status: string;
}
interface Claim {
  id: string; developer_id: string | null; project_id: string | null; customer_name: string; unit_label: string | null; deal_date: string;
  agreement_value: number; brokerage_pct: number; brokerage_amount: number; gst_pct: number; tds_pct: number;
  invoice_number: string | null; invoice_date: string | null; due_date: string | null; received_amount: number; status: string; notes: string | null;
}

const STATUS_LABEL: Record<string, string> = {
  not_invoiced: 'Invoice not raised', invoiced: 'Invoiced', part_received: 'Part received', received: 'Received', disputed: 'Disputed', written_off: 'Written off',
};
const STATUS_TONE: Record<string, string> = {
  not_invoiced: 'bg-amber-50 text-amber-800', invoiced: 'bg-indigo-50 text-indigo-800', part_received: 'bg-blue-50 text-blue-800',
  received: 'bg-emerald-50 text-emerald-800', disputed: 'bg-rose-50 text-rose-800', written_off: 'bg-slate-100 text-slate-600',
};

/** What should reach the bank: brokerage + GST, less TDS deducted on the base amount. */
export const expectedReceipt = (c: Pick<Claim, 'brokerage_amount' | 'gst_pct' | 'tds_pct'>) =>
  Number(c.brokerage_amount) * (1 + Number(c.gst_pct) / 100) - Number(c.brokerage_amount) * Number(c.tds_pct) / 100;

const today = () => new Date().toISOString().slice(0, 10);

export const BrokerageDesk: React.FC = () => {
  const { role } = useAuth();
  const canEdit = isAdminLevel(role);
  const [tab, setTab] = useState<'claims' | 'developers'>('claims');
  const [developers, setDevelopers] = useState<Developer[]>([]);
  const [claims, setClaims] = useState<Claim[]>([]);
  const [projects, setProjects] = useState<{ id: string; project_name: string; developer_id: string | null; brokerage_pct: number | null }[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');
  const [filter, setFilter] = useState('open');
  const [editClaim, setEditClaim] = useState<Partial<Claim> | null>(null);
  const [editDev, setEditDev] = useState<Partial<Developer> | null>(null);

  const load = useCallback(async () => {
    const [d, c, p] = await Promise.all([
      supabase.from('developers').select('*').order('name'),
      supabase.from('brokerage_claims').select('*').order('deal_date', { ascending: false }),
      supabase.from('projects').select('id, project_name, developer_id, brokerage_pct').order('project_name'),
    ]);
    const err = d.error || c.error || p.error;
    if (err) setError(err.message);
    setDevelopers(d.data || []); setClaims(c.data || []); setProjects(p.data || []);
    setLoading(false);
  }, []);
  useEffect(() => { load(); }, [load]);

  const devName = useMemo(() => new Map(developers.map(d => [d.id, d.name])), [developers]);
  const projName = useMemo(() => new Map(projects.map(p => [p.id, p.project_name])), [projects]);
  const isOverdue = (c: Claim) => !!c.due_date && c.due_date < today() && !['received', 'written_off'].includes(c.status);

  const totals = useMemo(() => {
    const live = claims.filter(c => c.status !== 'written_off');
    const earned = live.reduce((s, c) => s + Number(c.brokerage_amount), 0);
    const expected = live.reduce((s, c) => s + expectedReceipt(c), 0);
    const received = live.reduce((s, c) => s + Number(c.received_amount), 0);
    const overdue = live.filter(isOverdue).reduce((s, c) => s + Math.max(0, expectedReceipt(c) - Number(c.received_amount)), 0);
    const notInvoiced = live.filter(c => c.status === 'not_invoiced').length;
    return { earned, pending: Math.max(0, expected - received), received, overdue, notInvoiced };
  }, [claims]);

  const shown = claims.filter(c =>
    filter === 'all' ? true : filter === 'open' ? !['received', 'written_off'].includes(c.status) : filter === 'overdue' ? isOverdue(c) : c.status === filter);

  const doExport = () => exportRowsToExcel('brokerage-claims', 'Brokerage claims', shown.map(c => ({
    Buyer: c.customer_name, Developer: c.developer_id ? devName.get(c.developer_id) : '', Project: c.project_id ? projName.get(c.project_id) : '',
    Unit: c.unit_label, 'Deal date': c.deal_date, 'Agreement value': c.agreement_value, 'Brokerage %': c.brokerage_pct, Brokerage: c.brokerage_amount,
    'Expected in bank': Math.round(expectedReceipt(c)), Received: c.received_amount, 'Invoice no': c.invoice_number, 'Due date': c.due_date, Status: STATUS_LABEL[c.status],
  })));

  return (
    <div className="space-y-5">
      <PageHeader
        title="Brokerage Desk"
        subtitle="What every developer owes the firm: earned, invoiced, received and overdue."
        actions={<>
          <button className={btnGhost} onClick={doExport}><Download className="h-4 w-4" /> Export</button>
          {canEdit && tab === 'claims' && <button className={btnPrimary} onClick={() => setEditClaim({ deal_date: today(), gst_pct: 18, tds_pct: 5, brokerage_pct: 2, agreement_value: 0, brokerage_amount: 0, received_amount: 0 })}><Plus className="h-4 w-4" /> Add claim</button>}
          {canEdit && tab === 'developers' && <button className={btnPrimary} onClick={() => setEditDev({ default_brokerage_pct: 2, lead_validity_days: 60, status: 'active' })}><Plus className="h-4 w-4" /> Add developer</button>}
        </>}
      />
      <Hint id="brokerage-auto">A claim opens by itself when a deal is confirmed, using the project's brokerage % (or the developer's default). Link each project to its developer below so the right rate is picked up.</Hint>
      {error && <div className="bg-rose-50 border border-rose-200 text-rose-800 text-sm rounded-xl px-4 py-3">{error}</div>}

      <div className="grid grid-cols-2 lg:grid-cols-4 gap-3">
        <Stat label="Brokerage earned" value={inr(totals.earned)} hint="Before GST and TDS" />
        <Stat label="Received" value={inr(totals.received)} tone="good" />
        <Stat label="Still to come" value={inr(totals.pending)} tone="warn" hint={`${totals.notInvoiced} claim(s) not invoiced yet`} />
        <Stat label="Overdue" value={inr(totals.overdue)} tone={totals.overdue > 0 ? 'bad' : 'good'} hint="Past the due date" />
      </div>

      <div className="flex gap-2">
        {(['claims', 'developers'] as const).map(t => (
          <button key={t} onClick={() => setTab(t)} className={`px-4 py-2 rounded-full text-sm font-semibold ${tab === t ? 'bg-indigo-600 text-white' : 'glass-btn-ghost text-slate-700'}`}>
            {t === 'claims' ? `Claims (${claims.length})` : `Developers (${developers.length})`}
          </button>
        ))}
      </div>

      {loading ? <div className="flex justify-center py-16"><Loader2 className="h-6 w-6 animate-spin text-indigo-600" /></div> : tab === 'claims' ? (
        <Card title="Brokerage claims" icon={<Receipt className="h-4 w-4 text-indigo-600" />} right={
          <select className={`${inputCls} w-auto`} value={filter} onChange={e => setFilter(e.target.value)} aria-label="Filter claims">
            <option value="open">Open</option><option value="overdue">Overdue</option><option value="not_invoiced">Invoice not raised</option>
            <option value="invoiced">Invoiced</option><option value="part_received">Part received</option><option value="received">Received</option><option value="all">All</option>
          </select>}>
          {shown.length === 0 ? <p className="text-sm text-slate-500 text-center py-8">Nothing here. Confirm a deal or add a claim to start tracking brokerage.</p> : (
            <div className="overflow-x-auto -mx-5">
              <table className="w-full text-sm min-w-[820px]">
                <thead><tr className="text-left text-[11px] uppercase text-slate-500">
                  <th className="py-2 px-5">Buyer / unit</th><th className="py-2 px-3">Developer</th><th className="py-2 px-3 text-right">Brokerage</th>
                  <th className="py-2 px-3 text-right">Expected</th><th className="py-2 px-3 text-right">Received</th><th className="py-2 px-3">Due</th><th className="py-2 px-3">Status</th><th className="py-2 px-5" />
                </tr></thead>
                <tbody>
                  {shown.map(c => (
                    <tr key={c.id} className="border-t border-slate-100">
                      <td className="py-2.5 px-5"><p className="font-semibold text-slate-800">{c.customer_name}</p><p className="text-xs text-slate-500">{[c.project_id && projName.get(c.project_id), c.unit_label].filter(Boolean).join(' · ') || '—'}</p></td>
                      <td className="py-2.5 px-3">{(c.developer_id && devName.get(c.developer_id)) || <span className="text-amber-700 text-xs font-semibold">Not linked</span>}</td>
                      <td className="py-2.5 px-3 text-right">{inr(c.brokerage_amount)}<p className="text-xs text-slate-500">{Number(c.brokerage_pct)}%</p></td>
                      <td className="py-2.5 px-3 text-right">{inr(expectedReceipt(c))}</td>
                      <td className="py-2.5 px-3 text-right font-semibold text-emerald-700">{inr(c.received_amount)}</td>
                      <td className={`py-2.5 px-3 ${isOverdue(c) ? 'text-rose-700 font-semibold' : ''}`}>{c.due_date ? new Date(c.due_date).toLocaleDateString('en-IN') : '—'}</td>
                      <td className="py-2.5 px-3"><span className={`px-2 py-1 rounded-full text-xs font-semibold ${STATUS_TONE[c.status]}`}>{STATUS_LABEL[c.status]}</span></td>
                      <td className="py-2.5 px-5 text-right">{canEdit && <button aria-label="Edit claim" onClick={() => setEditClaim(c)} className="text-indigo-600 hover:text-indigo-800"><Pencil className="h-4 w-4" /></button>}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          )}
        </Card>
      ) : (
        <div className="grid md:grid-cols-2 xl:grid-cols-3 gap-4">
          {developers.length === 0 && <Card className="md:col-span-2 xl:col-span-3"><p className="text-sm text-slate-500 text-center py-8">Add the developers your firm is empanelled with.</p></Card>}
          {developers.map(d => {
            const mine = claims.filter(c => c.developer_id === d.id && c.status !== 'written_off');
            const pending = mine.reduce((s, c) => s + Math.max(0, expectedReceipt(c) - Number(c.received_amount)), 0);
            const expiring = d.agreement_valid_until && d.agreement_valid_until < new Date(Date.now() + 30 * 864e5).toISOString().slice(0, 10);
            return (
              <Card key={d.id}>
                <div className="flex items-start justify-between gap-2">
                  <div className="flex items-center gap-3">
                    <span className="h-10 w-10 rounded-xl bg-indigo-50 flex items-center justify-center"><Building className="h-5 w-5 text-indigo-600" /></span>
                    <div><p className="font-bold text-slate-900">{d.name}</p><p className="text-xs text-slate-500">{d.city || '—'} · {Number(d.default_brokerage_pct)}% brokerage</p></div>
                  </div>
                  {canEdit && <button aria-label="Edit developer" onClick={() => setEditDev(d)} className="text-indigo-600"><Pencil className="h-4 w-4" /></button>}
                </div>
                <dl className="mt-4 grid grid-cols-2 gap-2 text-sm">
                  <div><dt className="text-xs text-slate-500">Deals</dt><dd className="font-semibold">{mine.length}</dd></div>
                  <div><dt className="text-xs text-slate-500">Pending</dt><dd className="font-semibold text-amber-700">{inr(pending)}</dd></div>
                  <div><dt className="text-xs text-slate-500">Lead validity</dt><dd className="font-semibold">{d.lead_validity_days} days</dd></div>
                  <div><dt className="text-xs text-slate-500">Agreement till</dt><dd className={`font-semibold ${expiring ? 'text-rose-700' : ''}`}>{d.agreement_valid_until ? new Date(d.agreement_valid_until).toLocaleDateString('en-IN') : '—'}</dd></div>
                </dl>
                {d.payout_terms && <p className="text-xs text-slate-600 mt-3">{d.payout_terms}</p>}
                <p className="text-xs text-slate-500 mt-3">Projects: {projects.filter(p => p.developer_id === d.id).map(p => p.project_name).join(', ') || 'none linked'}</p>
              </Card>
            );
          })}
        </div>
      )}

      {editClaim && <ClaimModal claim={editClaim} developers={developers} projects={projects} onClose={() => setEditClaim(null)} onSaved={() => { setEditClaim(null); load(); }} />}
      {editDev && <DeveloperModal dev={editDev} projects={projects} onClose={() => setEditDev(null)} onSaved={() => { setEditDev(null); load(); }} />}
    </div>
  );
};

const num = (v: unknown) => Number(v) || 0;

const ClaimModal: React.FC<{ claim: Partial<Claim>; developers: Developer[]; projects: { id: string; project_name: string; developer_id: string | null; brokerage_pct: number | null }[]; onClose: () => void; onSaved: () => void }> = ({ claim, developers, projects, onClose, onSaved }) => {
  const [f, setF] = useState<Partial<Claim>>(claim);
  const [busy, setBusy] = useState(false);
  const [msg, setMsg] = useState('');
  const set = (k: keyof Claim, v: unknown) => setF(p => ({ ...p, [k]: v }));
  const brokerage = num(f.brokerage_amount) || Math.round(num(f.agreement_value) * num(f.brokerage_pct) / 100);
  const expected = expectedReceipt({ brokerage_amount: brokerage, gst_pct: num(f.gst_pct), tds_pct: num(f.tds_pct) });

  const pickProject = (id: string) => {
    const p = projects.find(x => x.id === id);
    const d = developers.find(x => x.id === p?.developer_id);
    setF(prev => ({ ...prev, project_id: id || null, developer_id: p?.developer_id ?? prev.developer_id ?? null, brokerage_pct: p?.brokerage_pct ?? d?.default_brokerage_pct ?? prev.brokerage_pct }));
  };

  const save = async () => {
    if (!f.customer_name?.trim()) { setMsg('Buyer name is required.'); return; }
    setBusy(true); setMsg('');
    const row = {
      customer_name: f.customer_name.trim(), developer_id: f.developer_id || null, project_id: f.project_id || null, unit_label: f.unit_label || null,
      deal_date: f.deal_date || today(), agreement_value: num(f.agreement_value), brokerage_pct: num(f.brokerage_pct), brokerage_amount: brokerage,
      gst_pct: num(f.gst_pct), tds_pct: num(f.tds_pct), invoice_number: f.invoice_number?.trim() || null, invoice_date: f.invoice_date || null,
      due_date: f.due_date || null, received_amount: num(f.received_amount), notes: f.notes || null,
      ...(f.status === 'disputed' || f.status === 'written_off' ? { status: f.status } : { status: 'not_invoiced' }),
    };
    const q = f.id ? supabase.from('brokerage_claims').update(row).eq('id', f.id) : supabase.from('brokerage_claims').insert(row);
    const { error } = await q;
    setBusy(false);
    if (error) { setMsg(error.message); return; }
    onSaved();
  };

  return (
    <Modal title={f.id ? 'Update claim' : 'Add brokerage claim'} onClose={onClose} wide>
      <div className="grid sm:grid-cols-2 gap-3">
        <Field label="Buyer name"><input className={inputCls} value={f.customer_name || ''} onChange={e => set('customer_name', e.target.value)} /></Field>
        <Field label="Unit"><input className={inputCls} value={f.unit_label || ''} onChange={e => set('unit_label', e.target.value)} placeholder="e.g. A-1204" /></Field>
        <Field label="Project"><select className={inputCls} value={f.project_id || ''} onChange={e => pickProject(e.target.value)}><option value="">—</option>{projects.map(p => <option key={p.id} value={p.id}>{p.project_name}</option>)}</select></Field>
        <Field label="Developer"><select className={inputCls} value={f.developer_id || ''} onChange={e => set('developer_id', e.target.value)}><option value="">—</option>{developers.map(d => <option key={d.id} value={d.id}>{d.name}</option>)}</select></Field>
        <Field label="Agreement value (₹)"><input type="number" className={inputCls} value={f.agreement_value ?? 0} onChange={e => { set('agreement_value', e.target.value); set('brokerage_amount', 0); }} /></Field>
        <Field label="Brokerage %"><input type="number" step="0.01" className={inputCls} value={f.brokerage_pct ?? 0} onChange={e => { set('brokerage_pct', e.target.value); set('brokerage_amount', 0); }} /></Field>
        <Field label="GST %"><input type="number" className={inputCls} value={f.gst_pct ?? 18} onChange={e => set('gst_pct', e.target.value)} /></Field>
        <Field label="TDS %"><input type="number" className={inputCls} value={f.tds_pct ?? 5} onChange={e => set('tds_pct', e.target.value)} /></Field>
        <Field label="Invoice number" hint="Entering this marks the claim as invoiced."><input className={inputCls} value={f.invoice_number || ''} onChange={e => set('invoice_number', e.target.value)} /></Field>
        <Field label="Invoice date"><input type="date" className={inputCls} value={f.invoice_date || ''} onChange={e => set('invoice_date', e.target.value)} /></Field>
        <Field label="Payment due date"><input type="date" className={inputCls} value={f.due_date || ''} onChange={e => set('due_date', e.target.value)} /></Field>
        <Field label="Received so far (₹)"><input type="number" className={inputCls} value={f.received_amount ?? 0} onChange={e => set('received_amount', e.target.value)} /></Field>
        <Field label="Special status"><select className={inputCls} value={f.status === 'disputed' || f.status === 'written_off' ? f.status : ''} onChange={e => set('status', e.target.value)}><option value="">Automatic</option><option value="disputed">Disputed</option><option value="written_off">Written off</option></select></Field>
        <Field label="Notes"><input className={inputCls} value={f.notes || ''} onChange={e => set('notes', e.target.value)} /></Field>
      </div>
      <div className="glass rounded-xl p-3 mt-4 grid grid-cols-3 text-center text-sm">
        <div><p className="text-xs text-slate-500">Brokerage</p><p className="font-bold">{inr(brokerage)}</p></div>
        <div><p className="text-xs text-slate-500">Expected in bank</p><p className="font-bold text-indigo-700">{inr(expected)}</p></div>
        <div><p className="text-xs text-slate-500">Balance</p><p className="font-bold text-amber-700">{inr(Math.max(0, expected - num(f.received_amount)))}</p></div>
      </div>
      {msg && <p className="text-sm text-rose-700 mt-3">{msg}</p>}
      <div className="flex justify-end gap-2 mt-5"><button className={btnGhost} onClick={onClose}>Cancel</button><button className={btnPrimary} disabled={busy} onClick={save}>{busy && <Loader2 className="h-4 w-4 animate-spin" />} Save</button></div>
    </Modal>
  );
};

const DeveloperModal: React.FC<{ dev: Partial<Developer>; projects: { id: string; project_name: string; developer_id: string | null }[]; onClose: () => void; onSaved: () => void }> = ({ dev, projects, onClose, onSaved }) => {
  const [f, setF] = useState<Partial<Developer>>(dev);
  const [linked, setLinked] = useState<string[]>(projects.filter(p => dev.id && p.developer_id === dev.id).map(p => p.id));
  const [busy, setBusy] = useState(false);
  const [msg, setMsg] = useState('');
  const set = (k: keyof Developer, v: unknown) => setF(p => ({ ...p, [k]: v }));

  const save = async () => {
    if (!f.name?.trim()) { setMsg('Developer name is required.'); return; }
    setBusy(true); setMsg('');
    const row = {
      name: f.name.trim(), contact_person: f.contact_person || null, phone: f.phone || null, email: f.email || null, city: f.city || null,
      rera_number: f.rera_number || null, empanelment_code: f.empanelment_code || null, agreement_valid_until: f.agreement_valid_until || null,
      default_brokerage_pct: num(f.default_brokerage_pct), payout_terms: f.payout_terms || null, lead_validity_days: num(f.lead_validity_days) || 60, status: f.status || 'active',
    };
    let id = f.id;
    if (id) { const { error } = await supabase.from('developers').update(row).eq('id', id); if (error) { setBusy(false); setMsg(error.message); return; } }
    else { const { data, error } = await supabase.from('developers').insert(row).select('id').single(); if (error || !data) { setBusy(false); setMsg(error?.message || 'Could not save.'); return; } id = data.id; }
    const before = projects.filter(p => p.developer_id === id).map(p => p.id);
    const add = linked.filter(x => !before.includes(x)); const remove = before.filter(x => !linked.includes(x));
    if (add.length) await supabase.from('projects').update({ developer_id: id }).in('id', add);
    if (remove.length) await supabase.from('projects').update({ developer_id: null }).in('id', remove);
    setBusy(false); onSaved();
  };

  return (
    <Modal title={f.id ? 'Edit developer' : 'Add developer'} onClose={onClose} wide>
      <div className="grid sm:grid-cols-2 gap-3">
        <Field label="Developer / builder name"><input className={inputCls} value={f.name || ''} onChange={e => set('name', e.target.value)} /></Field>
        <Field label="City"><input className={inputCls} value={f.city || ''} onChange={e => set('city', e.target.value)} /></Field>
        <Field label="Contact person"><input className={inputCls} value={f.contact_person || ''} onChange={e => set('contact_person', e.target.value)} /></Field>
        <Field label="Phone"><input className={inputCls} value={f.phone || ''} onChange={e => set('phone', e.target.value)} /></Field>
        <Field label="Email"><input type="email" className={inputCls} value={f.email || ''} onChange={e => set('email', e.target.value)} /></Field>
        <Field label="Your empanelment code"><input className={inputCls} value={f.empanelment_code || ''} onChange={e => set('empanelment_code', e.target.value)} /></Field>
        <Field label="Default brokerage %"><input type="number" step="0.01" className={inputCls} value={f.default_brokerage_pct ?? 2} onChange={e => set('default_brokerage_pct', e.target.value)} /></Field>
        <Field label="Lead tagging validity (days)"><input type="number" className={inputCls} value={f.lead_validity_days ?? 60} onChange={e => set('lead_validity_days', e.target.value)} /></Field>
        <Field label="Agreement valid until"><input type="date" className={inputCls} value={f.agreement_valid_until || ''} onChange={e => set('agreement_valid_until', e.target.value)} /></Field>
        <Field label="Status"><select className={inputCls} value={f.status || 'active'} onChange={e => set('status', e.target.value)}><option value="active">Active</option><option value="paused">Paused</option><option value="ended">Ended</option></select></Field>
        <Field label="Payout terms" className="sm:col-span-2"><input className={inputCls} value={f.payout_terms || ''} onChange={e => set('payout_terms', e.target.value)} placeholder="e.g. 50% after agreement, 50% after 20% buyer payment" /></Field>
        <Field label="Projects by this developer" className="sm:col-span-2">
          <div className="flex flex-wrap gap-2 max-h-28 overflow-y-auto">
            {projects.length === 0 && <span className="text-xs text-slate-500">No projects yet. Add them in Developer Projects.</span>}
            {projects.map(p => (
              <button type="button" key={p.id} onClick={() => setLinked(l => l.includes(p.id) ? l.filter(x => x !== p.id) : [...l, p.id])} className={`px-3 py-1.5 rounded-full text-xs font-semibold ${linked.includes(p.id) ? 'bg-indigo-600 text-white' : 'glass-btn-ghost text-slate-700'}`}>{p.project_name}</button>
            ))}
          </div>
        </Field>
      </div>
      {msg && <p className="text-sm text-rose-700 mt-3">{msg}</p>}
      <div className="flex justify-end gap-2 mt-5"><button className={btnGhost} onClick={onClose}>Cancel</button><button className={btnPrimary} disabled={busy} onClick={save}>{busy && <Loader2 className="h-4 w-4 animate-spin" />} Save</button></div>
    </Modal>
  );
};
