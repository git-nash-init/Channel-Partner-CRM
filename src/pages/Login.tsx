import React, { useState } from 'react';
import { useNavigate, Link } from 'react-router-dom';
import { useAuth } from '../hooks/useAuth';
import { BRAND, BrandMark } from '../config/brand';
import { isSupabaseConfigured } from '../services/supabaseClient';
import { Lock, Mail, AlertCircle, ArrowRight, Eye, EyeOff, PhoneForwarded, Zap, IndianRupee } from 'lucide-react';

const POINTS = [
  { icon: PhoneForwarded, title: 'Power dialer', text: 'Call through thousands of leads, one tap each.' },
  { icon: Zap, title: 'Meta leads, shared in turn', text: 'Ad leads land and are assigned in seconds.' },
  { icon: IndianRupee, title: 'Brokerage desk', text: 'Know what every developer owes you.' },
];

export const Login: React.FC = () => {
  const { login, user } = useAuth();
  const navigate = useNavigate();
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [showPassword, setShowPassword] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [loading, setLoading] = useState(false);

  React.useEffect(() => { if (user) navigate('/'); }, [user, navigate]);

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!email || !password) { setError('Enter your email and password.'); return; }
    setError(null);
    setLoading(true);
    try {
      const { error: loginError } = await login(email, password);
      if (loginError) setError(loginError.message || 'Email or password is incorrect.');
      else navigate('/');
    } catch (err: any) {
      setError(err.message || 'Could not sign in. Check your connection and try again.');
    } finally {
      setLoading(false);
    }
  };

  const field = 'block w-full pl-10 pr-10 py-3 border rounded-xl text-slate-800 text-sm disabled:opacity-50';

  return (
    <div className="min-h-screen flex items-center justify-center p-4 sm:p-8">
      <div className="w-full max-w-5xl grid lg:grid-cols-2 gap-5 items-stretch">
        <div className="hidden lg:flex glass-dark glass-blur rounded-3xl p-10 flex-col justify-between text-white rise-in">
          <div className="flex items-center gap-3">
            <BrandMark className="h-11 w-11" />
            <div>
              <p className="font-display font-bold text-xl leading-none">{BRAND.name}</p>
              <p className="text-xs text-cyan-100/70 mt-1">{BRAND.tagline}</p>
            </div>
          </div>
          <div>
            <h1 className="text-4xl font-extrabold leading-tight">{BRAND.pitch}</h1>
            <ul className="mt-8 space-y-4">
              {POINTS.map(p => (
                <li key={p.title} className="flex items-start gap-3">
                  <span className="h-9 w-9 rounded-xl bg-white/10 border border-white/20 flex items-center justify-center flex-shrink-0"><p.icon className="h-4 w-4 text-cyan-200" /></span>
                  <span><span className="block font-semibold">{p.title}</span><span className="block text-sm text-slate-300">{p.text}</span></span>
                </li>
              ))}
            </ul>
          </div>
          <p className="text-xs text-slate-400">&copy; {new Date().getFullYear()} {BRAND.name}</p>
        </div>

        <div className="glass-strong glass-blur rounded-3xl p-8 sm:p-10 flex flex-col justify-center rise-in">
          <div className="lg:hidden flex items-center gap-3 mb-6">
            <span className="glass-dark rounded-2xl p-1.5"><BrandMark className="h-9 w-9" /></span>
            <p className="font-display font-bold text-xl text-slate-900">{BRAND.name}</p>
          </div>
          <h2 className="text-2xl font-bold text-slate-900">Sign in</h2>
          <p className="text-slate-600 mt-1 text-sm">Use the email and password your admin sent you on WhatsApp.</p>

          {!isSupabaseConfigured && (
            <div role="alert" className="mt-5 bg-amber-50 border border-amber-200 text-amber-900 px-4 py-3 rounded-xl text-sm">
              The database is not connected yet. Add <code>VITE_SUPABASE_URL</code> and <code>VITE_SUPABASE_PUBLISHABLE_KEY</code> to the <code>.env</code> file, then restart the app.
            </div>
          )}

          {error && (
            <div role="alert" className="mt-5 bg-rose-50 border border-rose-200 text-rose-800 px-4 py-3 rounded-xl flex items-start gap-2.5">
              <AlertCircle className="h-5 w-5 text-rose-600 flex-shrink-0 mt-0.5" />
              <span className="text-sm font-medium leading-tight">{error}</span>
            </div>
          )}

          <form className="space-y-5 mt-6" onSubmit={handleSubmit}>
            <div>
              <label htmlFor="email" className="block text-sm font-semibold text-slate-700 mb-2">Email</label>
              <div className="relative">
                <Mail className="h-4 w-4 text-slate-400 absolute left-3.5 top-1/2 -translate-y-1/2 pointer-events-none" />
                <input id="email" type="email" autoComplete="username" required placeholder="you@yourfirm.com" value={email} onChange={e => setEmail(e.target.value)} disabled={loading} className={field} />
              </div>
            </div>
            <div>
              <div className="flex justify-between items-center mb-2">
                <label htmlFor="password" className="block text-sm font-semibold text-slate-700">Password</label>
                <Link to="/forgot-password" className="text-xs font-semibold text-indigo-600 hover:text-indigo-800 hover:underline">Forgot password?</Link>
              </div>
              <div className="relative">
                <Lock className="h-4 w-4 text-slate-400 absolute left-3.5 top-1/2 -translate-y-1/2 pointer-events-none" />
                <input id="password" type={showPassword ? 'text' : 'password'} autoComplete="current-password" required value={password} onChange={e => setPassword(e.target.value)} disabled={loading} className={field} />
                <button type="button" aria-label={showPassword ? 'Hide password' : 'Show password'} onClick={() => setShowPassword(!showPassword)} className="absolute inset-y-0 right-0 pr-3 flex items-center text-slate-400 hover:text-slate-600">
                  {showPassword ? <EyeOff className="h-4 w-4" /> : <Eye className="h-4 w-4" />}
                </button>
              </div>
            </div>
            <button type="submit" disabled={loading} className="glass-btn-primary w-full flex items-center justify-center px-4 py-3 rounded-xl text-sm font-semibold disabled:opacity-50 disabled:cursor-not-allowed">
              {loading ? <span className="h-5 w-5 border-2 border-white/30 border-t-white rounded-full animate-spin" /> : <span className="flex items-center">Sign in <ArrowRight className="ml-2 h-4 w-4" /></span>}
            </button>
          </form>
        </div>
      </div>
    </div>
  );
};
