import React, { useMemo, useState } from 'react';
import { PageHeader, Card, Field, inputCls, btnPrimary, btnGhost, inr } from '../components/ui/Glass';
import { Calculator, IndianRupee, MessageCircle, Copy, Check, Landmark } from 'lucide-react';

const n = (v: string) => Number(v) || 0;

const EmiCalculator: React.FC = () => {
  const [price, setPrice] = useState('7500000');
  const [down, setDown] = useState('20');
  const [rate, setRate] = useState('8.75');
  const [years, setYears] = useState('20');
  const r = useMemo(() => {
    const loan = n(price) * (1 - n(down) / 100);
    const m = n(rate) / 12 / 100;
    const months = n(years) * 12;
    const emi = m > 0 && months > 0 ? (loan * m * Math.pow(1 + m, months)) / (Math.pow(1 + m, months) - 1) : months > 0 ? loan / months : 0;
    return { loan, emi, interest: emi * months - loan, downAmt: n(price) * n(down) / 100 };
  }, [price, down, rate, years]);
  return (
    <Card title="Home loan EMI" icon={<Calculator className="h-4 w-4 text-indigo-600" />}>
      <div className="grid grid-cols-2 gap-3">
        <Field label="Property price (₹)"><input type="number" className={inputCls} value={price} onChange={e => setPrice(e.target.value)} /></Field>
        <Field label="Down payment %"><input type="number" className={inputCls} value={down} onChange={e => setDown(e.target.value)} /></Field>
        <Field label="Interest rate % a year"><input type="number" step="0.05" className={inputCls} value={rate} onChange={e => setRate(e.target.value)} /></Field>
        <Field label="Tenure (years)"><input type="number" className={inputCls} value={years} onChange={e => setYears(e.target.value)} /></Field>
      </div>
      <div className="glass rounded-xl p-4 mt-4 text-center">
        <p className="text-xs text-slate-500">Monthly EMI</p>
        <p className="text-3xl font-bold text-indigo-700 font-display">{inr(r.emi)}</p>
        <p className="text-xs text-slate-600 mt-2">Loan {inr(r.loan)} · Down payment {inr(r.downAmt)} · Total interest {inr(Math.max(0, r.interest))}</p>
      </div>
    </Card>
  );
};

const BrokerageCalculator: React.FC = () => {
  const [value, setValue] = useState('7500000');
  const [pct, setPct] = useState('2');
  const [gst, setGst] = useState('18');
  const [tds, setTds] = useState('5');
  const [share, setShare] = useState('0');
  const base = n(value) * n(pct) / 100;
  const inBank = base * (1 + n(gst) / 100) - base * n(tds) / 100;
  const partner = base * n(share) / 100;
  return (
    <Card title="Brokerage on a deal" icon={<IndianRupee className="h-4 w-4 text-indigo-600" />}>
      <div className="grid grid-cols-2 gap-3">
        <Field label="Agreement value (₹)"><input type="number" className={inputCls} value={value} onChange={e => setValue(e.target.value)} /></Field>
        <Field label="Brokerage %"><input type="number" step="0.05" className={inputCls} value={pct} onChange={e => setPct(e.target.value)} /></Field>
        <Field label="GST %"><input type="number" className={inputCls} value={gst} onChange={e => setGst(e.target.value)} /></Field>
        <Field label="TDS %"><input type="number" className={inputCls} value={tds} onChange={e => setTds(e.target.value)} /></Field>
        <Field label="Associate partner share %" hint="If a sub-broker referred the buyer." className="col-span-2"><input type="number" className={inputCls} value={share} onChange={e => setShare(e.target.value)} /></Field>
      </div>
      <dl className="glass rounded-xl p-4 mt-4 grid grid-cols-2 gap-3 text-sm">
        <div><dt className="text-xs text-slate-500">Brokerage</dt><dd className="font-bold text-lg">{inr(base)}</dd></div>
        <div><dt className="text-xs text-slate-500">Lands in bank</dt><dd className="font-bold text-lg text-indigo-700">{inr(inBank)}</dd></div>
        <div><dt className="text-xs text-slate-500">Partner payout</dt><dd className="font-semibold">{inr(partner)}</dd></div>
        <div><dt className="text-xs text-slate-500">Firm keeps (before tax)</dt><dd className="font-semibold text-emerald-700">{inr(base - partner)}</dd></div>
      </dl>
    </Card>
  );
};

const CostSheet: React.FC = () => {
  const [value, setValue] = useState('7500000');
  const [stamp, setStamp] = useState('6');
  const [reg, setReg] = useState('30000');
  const [gst, setGst] = useState('5');
  const [other, setOther] = useState('0');
  const stampAmt = n(value) * n(stamp) / 100;
  const gstAmt = n(value) * n(gst) / 100;
  const total = n(value) + stampAmt + gstAmt + n(reg) + n(other);
  return (
    <Card title="All-in cost for the buyer" icon={<Landmark className="h-4 w-4 text-indigo-600" />}>
      <div className="grid grid-cols-2 gap-3">
        <Field label="Agreement value (₹)"><input type="number" className={inputCls} value={value} onChange={e => setValue(e.target.value)} /></Field>
        <Field label="Stamp duty %" hint="Varies by state and buyer."><input type="number" step="0.5" className={inputCls} value={stamp} onChange={e => setStamp(e.target.value)} /></Field>
        <Field label="GST %" hint="Under-construction units only."><input type="number" className={inputCls} value={gst} onChange={e => setGst(e.target.value)} /></Field>
        <Field label="Registration (₹)"><input type="number" className={inputCls} value={reg} onChange={e => setReg(e.target.value)} /></Field>
        <Field label="Other charges (₹)" className="col-span-2"><input type="number" className={inputCls} value={other} onChange={e => setOther(e.target.value)} /></Field>
      </div>
      <div className="glass rounded-xl p-4 mt-4 text-center">
        <p className="text-xs text-slate-500">Buyer pays in total</p>
        <p className="text-3xl font-bold text-indigo-700 font-display">{inr(total)}</p>
        <p className="text-xs text-slate-600 mt-2">Stamp duty {inr(stampAmt)} · GST {inr(gstAmt)}</p>
      </div>
      <p className="text-[11px] text-slate-500 mt-2">An estimate for conversation. Confirm exact rates with the developer's cost sheet.</p>
    </Card>
  );
};

const TEMPLATES: { label: string; body: string }[] = [
  { label: 'First hello', body: 'Hi {name}, this is {me}. You enquired about {project}. When is a good time for a quick 2-minute call?' },
  { label: 'Visit confirmation', body: 'Hi {name}, confirming your site visit to {project} on {when}. I will meet you at the sales office. Please carry a photo ID.' },
  { label: 'After the visit', body: 'Hi {name}, thank you for visiting {project} today. Sharing the cost sheet and floor plan shortly. Any questions, just reply here.' },
  { label: 'Gentle nudge', body: 'Hi {name}, just checking in on {project}. A few units in your budget are still open. Shall I hold one for you till {when}?' },
];

const PitchBuilder: React.FC = () => {
  const [tpl, setTpl] = useState(0);
  const [v, setV] = useState({ name: '', me: '', project: '', when: '', phone: '' });
  const [copied, setCopied] = useState(false);
  const text = TEMPLATES[tpl].body.replace(/\{(\w+)\}/g, (_, k: string) => (v as Record<string, string>)[k] || `[${k}]`);
  const d = v.phone.replace(/\D/g, '');
  const wa = d.length >= 10 ? `https://wa.me/${d.length === 10 ? '91' + d : d}?text=${encodeURIComponent(text)}` : '';
  return (
    <Card title="WhatsApp message builder" icon={<MessageCircle className="h-4 w-4 text-indigo-600" />} className="lg:col-span-2">
      <div className="flex flex-wrap gap-2">
        {TEMPLATES.map((t, i) => <button key={t.label} onClick={() => setTpl(i)} className={`px-3 py-1.5 rounded-full text-xs font-semibold ${tpl === i ? 'bg-indigo-600 text-white' : 'glass-btn-ghost text-slate-700'}`}>{t.label}</button>)}
      </div>
      <div className="grid sm:grid-cols-5 gap-3 mt-4">
        <Field label="Buyer name"><input className={inputCls} value={v.name} onChange={e => setV({ ...v, name: e.target.value })} /></Field>
        <Field label="Your name"><input className={inputCls} value={v.me} onChange={e => setV({ ...v, me: e.target.value })} /></Field>
        <Field label="Project"><input className={inputCls} value={v.project} onChange={e => setV({ ...v, project: e.target.value })} /></Field>
        <Field label="Date / time"><input className={inputCls} value={v.when} onChange={e => setV({ ...v, when: e.target.value })} placeholder="Sat 11 am" /></Field>
        <Field label="Buyer's mobile"><input inputMode="tel" className={inputCls} value={v.phone} onChange={e => setV({ ...v, phone: e.target.value })} /></Field>
      </div>
      <p className="glass rounded-xl p-4 mt-4 text-sm text-slate-800 whitespace-pre-wrap">{text}</p>
      <div className="flex flex-wrap gap-2 mt-3">
        <button className={btnGhost} onClick={() => { navigator.clipboard?.writeText(text); setCopied(true); setTimeout(() => setCopied(false), 1500); }}>{copied ? <Check className="h-4 w-4 text-emerald-600" /> : <Copy className="h-4 w-4" />} {copied ? 'Copied' : 'Copy text'}</button>
        {wa ? <a className={btnPrimary} href={wa} target="_blank" rel="noreferrer"><MessageCircle className="h-4 w-4" /> Open in WhatsApp</a> : <span className="text-xs text-slate-500 self-center">Enter the buyer's mobile to open WhatsApp directly.</span>}
      </div>
    </Card>
  );
};

export const Toolkit: React.FC = () => (
  <div className="space-y-5">
    <PageHeader title="Toolkit" subtitle="Quick answers while you are on a call with a buyer. Nothing here is saved." />
    <div className="grid lg:grid-cols-2 gap-4">
      <EmiCalculator />
      <BrokerageCalculator />
      <CostSheet />
      <PitchBuilder />
    </div>
  </div>
);
