import React from 'react';
import { Lightbulb, X } from 'lucide-react';

export const PageHeader: React.FC<{ title: string; subtitle: string; actions?: React.ReactNode }> = ({ title, subtitle, actions }) => (
  <div className="flex flex-col sm:flex-row sm:items-end sm:justify-between gap-3 rise-in">
    <div>
      <h2 className="text-2xl font-bold text-slate-900">{title}</h2>
      <p className="text-sm text-slate-600 mt-1 max-w-2xl">{subtitle}</p>
    </div>
    {actions && <div className="flex flex-wrap items-center gap-2">{actions}</div>}
  </div>
);

export const Card: React.FC<{ title?: string; icon?: React.ReactNode; right?: React.ReactNode; className?: string; children: React.ReactNode }> = ({ title, icon, right, className = '', children }) => (
  <section className={`glass rounded-2xl p-5 rise-in ${className}`}>
    {(title || right) && (
      <div className="flex items-center justify-between gap-3 mb-4">
        <h3 className="text-sm font-bold text-slate-800 flex items-center gap-2">{icon}{title}</h3>
        {right}
      </div>
    )}
    {children}
  </section>
);

export const Stat: React.FC<{ label: string; value: React.ReactNode; hint?: string; tone?: 'ocean' | 'good' | 'warn' | 'bad' }> = ({ label, value, hint, tone = 'ocean' }) => {
  const tones = { ocean: 'text-indigo-700', good: 'text-emerald-700', warn: 'text-amber-700', bad: 'text-rose-700' };
  return (
    <div className="glass rounded-2xl p-4 rise-in">
      <p className="text-[11px] font-semibold uppercase tracking-wider text-slate-500">{label}</p>
      <p className={`text-2xl font-bold mt-1 font-display ${tones[tone]}`}>{value}</p>
      {hint && <p className="text-xs text-slate-500 mt-1">{hint}</p>}
    </div>
  );
};

export const Field: React.FC<{ label: string; hint?: string; children: React.ReactNode; className?: string }> = ({ label, hint, children, className = '' }) => (
  <label className={`block ${className}`}>
    <span className="block text-xs font-semibold text-slate-700 mb-1">{label}</span>
    {children}
    {hint && <span className="block text-[11px] text-slate-500 mt-1">{hint}</span>}
  </label>
);

export const inputCls = 'w-full px-3 py-2 rounded-xl border text-sm text-slate-800';
export const btnPrimary = 'glass-btn-primary inline-flex items-center justify-center gap-2 px-4 py-2 rounded-xl text-sm font-semibold disabled:opacity-50';
export const btnGhost = 'glass-btn-ghost inline-flex items-center justify-center gap-2 px-4 py-2 rounded-xl text-sm font-semibold text-slate-700 disabled:opacity-50';

/** Inline coaching note. Dismissal is remembered per key. */
export const Hint: React.FC<{ id: string; children: React.ReactNode }> = ({ id, children }) => {
  const key = `hint-dismissed-${id}`;
  const [gone, setGone] = React.useState(() => { try { return localStorage.getItem(key) === '1'; } catch { return false; } });
  if (gone) return null;
  return (
    <div className="glass rounded-2xl px-4 py-3 flex items-start gap-3 border-l-4 !border-l-indigo-400">
      <Lightbulb className="h-4 w-4 text-indigo-600 mt-0.5 flex-shrink-0" />
      <div className="text-sm text-slate-700 flex-1">{children}</div>
      <button
        aria-label="Dismiss tip"
        onClick={() => { setGone(true); try { localStorage.setItem(key, '1'); } catch { /* private mode */ } }}
        className="text-slate-400 hover:text-slate-700"
      >
        <X className="h-4 w-4" />
      </button>
    </div>
  );
};

export const Modal: React.FC<{ title: string; onClose: () => void; children: React.ReactNode; wide?: boolean }> = ({ title, onClose, children, wide }) => (
  <div className="fixed inset-0 z-50 overflow-y-auto flex items-center justify-center p-4">
    <div className="fixed inset-0 bg-slate-900/60" onClick={onClose} />
    <div className={`relative glass-strong rounded-2xl w-full ${wide ? 'max-w-2xl' : 'max-w-lg'} p-6 rise-in`}>
      <div className="flex items-center justify-between mb-4">
        <h3 className="text-lg font-bold text-slate-900">{title}</h3>
        <button aria-label="Close" onClick={onClose} className="text-slate-400 hover:text-slate-700"><X className="h-5 w-5" /></button>
      </div>
      {children}
    </div>
  </div>
);

export const inr = (n: number) => '₹' + Math.round(n || 0).toLocaleString('en-IN');
