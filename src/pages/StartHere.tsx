import React, { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { supabase } from '../services/supabaseClient';
import { useAuth } from '../hooks/useAuth';
import { isAdminLevel } from '../utils/permissions';
import { PageHeader, Card } from '../components/ui/Glass';
import { CheckCircle2, Circle, ArrowRight, Loader2 } from 'lucide-react';

interface Step { key: string; title: string; why: string; to: string; cta: string; adminOnly?: boolean; table?: string; filter?: (q: any) => any }

/** Ordered so each step makes the next one possible. A step ticks itself once its data exists. */
const STEPS: Step[] = [
  { key: 'team', title: 'Add your team', why: 'Create a login for each person. Their details reach them on WhatsApp.', to: '/employees', cta: 'Open Team', adminOnly: true, table: 'employees' },
  { key: 'wa', title: 'Link the firm\'s WhatsApp', why: 'Scan the QR once so welcome messages and login details can be sent.', to: '/settings', cta: 'Open Preferences', adminOnly: true, table: 'whatsapp_session', filter: q => q.eq('status', 'connected') },
  { key: 'dev', title: 'Add the developers you work with', why: 'Their brokerage % drives every brokerage claim.', to: '/brokerage', cta: 'Open Brokerage Desk', adminOnly: true, table: 'developers' },
  { key: 'proj', title: 'Add a project', why: 'Every lead, visit and deal belongs to a project.', to: '/projects', cta: 'Open Developer Projects', adminOnly: true, table: 'projects' },
  { key: 'rule', title: 'Set up lead sharing', why: 'New leads are handed to your team in turn, so nobody waits.', to: '/lead-capture', cta: 'Open Lead Capture', adminOnly: true, table: 'lead_distribution_rules' },
  { key: 'meta', title: 'Connect Meta lead forms', why: 'Ad leads arrive on their own instead of being typed in.', to: '/lead-capture', cta: 'Open Lead Capture', adminOnly: true, table: 'meta_lead_forms' },
  { key: 'lead', title: 'Add or import your first leads', why: 'Type one in, or upload an Excel sheet of thousands.', to: '/leads', cta: 'Open Buyer Leads', table: 'leads' },
  { key: 'dial', title: 'Build a call list', why: 'Turn a pile of leads into a queue your callers can work through.', to: '/dialer', cta: 'Open Power Dialer', adminOnly: true, table: 'dialer_lists' },
  { key: 'punch', title: 'Punch in', why: 'Daily in and out time for everyone, with late marks.', to: '/attendance', cta: 'Open Punch In / Out', table: 'attendance' },
  { key: 'deal', title: 'Record your first deal', why: 'A confirmed deal opens its brokerage claim automatically.', to: '/bookings', cta: 'Open Deals', table: 'bookings' },
];

export const StartHere: React.FC = () => {
  const { role, profile } = useAuth();
  const admin = isAdminLevel(role);
  const [done, setDone] = useState<Record<string, boolean>>({});
  const [loading, setLoading] = useState(true);
  const steps = STEPS.filter(s => admin || !s.adminOnly);

  useEffect(() => {
    let alive = true;
    Promise.all(steps.map(async s => {
      let q: any = supabase.from(s.table!).select('*', { count: 'exact', head: true });
      if (s.filter) q = s.filter(q);
      const { count, error } = await q;
      return [s.key, !error && (count || 0) > 0] as const;
    })).then(rows => { if (alive) { setDone(Object.fromEntries(rows)); setLoading(false); } });
    return () => { alive = false; };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [admin]);

  const complete = steps.filter(s => done[s.key]).length;
  const pct = steps.length ? Math.round((complete / steps.length) * 100) : 0;
  const next = steps.find(s => !done[s.key]);

  return (
    <div className="space-y-5 max-w-3xl">
      <PageHeader title={`Welcome${profile?.full_name ? ', ' + profile.full_name.split(' ')[0] : ''}`} subtitle="A short checklist to get the firm fully running. Each step ticks itself when it is done. The Guide me button at the top explains any screen you are on." />
      <Card>
        <div className="flex items-center justify-between text-sm">
          <span className="font-semibold text-slate-800">{complete} of {steps.length} done</span>
          <span className="font-bold text-indigo-700">{pct}%</span>
        </div>
        <div className="h-2.5 rounded-full bg-white/50 overflow-hidden mt-2">
          <div className="h-full rounded-full bg-gradient-to-r from-indigo-600 to-teal-400 transition-all" style={{ width: `${pct}%` }} />
        </div>
        {!loading && !next && <p className="text-sm text-emerald-700 font-semibold mt-3">Everything is set up. The Command Deck is your home from here.</p>}
      </Card>

      {loading ? <div className="flex justify-center py-10"><Loader2 className="h-6 w-6 animate-spin text-indigo-600" /></div> : (
        <ol className="space-y-3">
          {steps.map((s, i) => {
            const isDone = done[s.key];
            const isNext = next?.key === s.key;
            return (
              <li key={s.key} className={`glass rounded-2xl p-4 flex items-center gap-4 rise-in ${isNext ? 'ring-2 ring-indigo-400' : ''} ${isDone ? 'opacity-70' : ''}`}>
                {isDone ? <CheckCircle2 className="h-6 w-6 text-emerald-600 flex-shrink-0" /> : <Circle className="h-6 w-6 text-slate-400 flex-shrink-0" />}
                <div className="flex-1 min-w-0">
                  <p className="font-semibold text-slate-900">{i + 1}. {s.title}{isNext && <span className="ml-2 text-[10px] font-bold uppercase text-indigo-700">Do this next</span>}</p>
                  <p className="text-sm text-slate-600">{s.why}</p>
                </div>
                <Link to={s.to} className={`${isNext ? 'glass-btn-primary' : 'glass-btn-ghost text-slate-700'} flex-shrink-0 inline-flex items-center gap-1.5 px-3 py-2 rounded-xl text-xs font-semibold`}>
                  {s.cta} <ArrowRight className="h-3.5 w-3.5" />
                </Link>
              </li>
            );
          })}
        </ol>
      )}
    </div>
  );
};
