import React from 'react';
import { Link } from 'react-router-dom';
import { X, Compass, ArrowRight } from 'lucide-react';

interface Guide { title: string; what: string; steps: string[]; tip?: string }

/** What each screen is for and the usual order of work on it. */
const GUIDES: Record<string, Guide> = {
  '/': {
    title: 'Command Deck',
    what: 'Your day at a glance: fresh leads, callbacks due, visits coming up and deals closed.',
    steps: ['Punch in from Punch In / Out when you start.', 'Clear the callbacks due today first.', 'Check upcoming visits and confirm each one by phone.'],
    tip: 'Pin the screens you use most: hover a menu item and click the pin.',
  },
  '/leads': {
    title: 'Buyer Leads',
    what: 'Every buyer enquiry, whoever sourced it. Each lead has an owner, a project and a status.',
    steps: ['Add a lead, or let Meta ads and imports bring them in.', 'Open a lead to call, WhatsApp, add a remark or set a callback.', 'Move the status forward after every conversation so reports stay honest.'],
    tip: 'A mobile number can exist only once per project. A duplicate means someone already has that buyer.',
  },
  '/dialer': {
    title: 'Power Dialer',
    what: 'Work through thousands of leads without hunting for the next number.',
    steps: ['An admin builds a call list and splits it across callers.', 'Press Call, speak, then pick an outcome.', 'The next lead loads by itself. Callbacks land in Callbacks.'],
    tip: 'On a phone the Call button opens your dialer directly.',
  },
  '/follow-ups': {
    title: 'Callbacks',
    what: 'Promises to call back. Nothing here should ever be overdue.',
    steps: ['Start with overdue, then today.', 'Mark each one done with an outcome.', 'Set the next callback before you close it.'],
  },
  '/site-visits': {
    title: 'Visits & Tagging',
    what: 'Site visits and the tagging that protects your brokerage on a buyer.',
    steps: ['Log the visit before the buyer reaches the site.', 'Share the verification code with the developer desk.', 'Convert the visit into a lead if it is a walk-in.'],
    tip: 'Tagging has a validity window set by each developer. Re-tag before it lapses.',
  },
  '/bulk-uploads': {
    title: 'Lead Imports',
    what: 'Upload an Excel sheet of leads in one go.',
    steps: ['Download the sample sheet and keep its column names.', 'Upload and choose the project.', 'Send the imported leads to a Power Dialer list.'],
  },
  '/lead-capture': {
    title: 'Lead Capture',
    what: 'Bring Meta ad leads in automatically, share them out fairly and greet them on WhatsApp.',
    steps: ['Map each Meta lead form to a project.', 'Create a sharing rule with the people who should receive leads.', 'Switch on the welcome message.'],
  },
  '/bookings': {
    title: 'Deals',
    what: 'Bookings you have closed. A confirmed deal opens a brokerage claim automatically.',
    steps: ['Create the deal from the lead once the token is paid.', 'Fill the agreement value carefully: brokerage is calculated from it.', 'Track the buyer\'s payments in Buyer Collections.'],
  },
  '/brokerage': {
    title: 'Brokerage Desk',
    what: 'What each developer owes you, what is invoiced and what has landed in the bank.',
    steps: ['Add the developers you are empanelled with and their brokerage %.', 'Raise an invoice on each claim and enter its number.', 'Record money received. Anything past its due date turns red.'],
    tip: 'Expected receipt is brokerage plus GST minus TDS.',
  },
  '/payments': { title: 'Buyer Collections', what: 'Payments made by buyers against their deals.', steps: ['Record each payment with its mode and reference.', 'Developers usually release brokerage only after the buyer crosses a payment milestone, so keep this current.'] },
  '/projects': { title: 'Developer Projects', what: 'The projects you sell, with towers and payment plans.', steps: ['Add a project and link it to its developer in Brokerage Desk.', 'Add towers and floors.', 'Assign team members so they can see its leads.'] },
  '/inventory': { title: 'Unit Availability', what: 'Units shared by developers and their current status.', steps: ['Keep status fresh after every developer update.', 'Hold a unit while a buyer decides.'] },
  '/channel-partners': { title: 'Associate Partners', what: 'Sub-brokers and referral partners who pass you buyers.', steps: ['Add the partner with KYC and bank details.', 'Set their referral fee per project.', 'Their payouts appear when a referred deal closes.'] },
  '/cp-outreach': { title: 'Partner Meets', what: 'Field meetings with associate partners.', steps: ['Log each meet with location and outcome.', 'Admins approve the meet reports.'] },
  '/marketing': { title: 'Campaigns', what: 'Campaign spend and results, and WhatsApp broadcasts.', steps: ['Create a campaign per project and platform.', 'Update spend weekly to see cost per lead.'] },
  '/attendance': { title: 'Punch In / Out', what: 'Daily in and out time for the whole team.', steps: ['Punch in when you start, punch out when you leave.', 'Allow location so field visits are recorded.', 'Admins see late marks and can export the month.'] },
  '/targets': { title: 'Goals', what: 'Monthly visit and deal targets per person.', steps: ['Admins set a target and period.', 'Progress fills in automatically from visits and deals.'] },
  '/employees': { title: 'Team', what: 'User accounts for your 7 to 8 people.', steps: ['Add a person with their role and WhatsApp number.', 'Their login details go to them on WhatsApp.', 'Deactivate an account the day someone leaves.'] },
  '/reports': { title: 'Insights', what: 'Performance by person, source and project.', steps: ['Pick a date range.', 'Export to Excel for your monthly review.'] },
  '/toolkit': { title: 'Toolkit', what: 'Quick calculators and message drafts for conversations with buyers.', steps: ['Use the EMI calculator during a call.', 'Build a WhatsApp pitch and send it in one tap.'] },
  '/settings': { title: 'Preferences', what: 'Your password and the WhatsApp connection.', steps: ['Change your password here.', 'Admins link the firm\'s WhatsApp number by scanning the QR.'] },
  '/start-here': { title: 'Start Here', what: 'A checklist that takes a new firm from empty to fully running.', steps: ['Work through it top to bottom.', 'Each item ticks itself when the data exists.'] },
};

export const GuideDrawer: React.FC<{ open: boolean; onClose: () => void; path: string }> = ({ open, onClose, path }) => {
  if (!open) return null;
  const g = GUIDES[path] || GUIDES['/' + path.split('/')[1]] || GUIDES['/'];
  return (
    <div className="fixed inset-0 z-[90]">
      <div className="absolute inset-0 bg-slate-900/60" onClick={onClose} />
      <aside className="absolute right-0 top-0 bottom-0 w-full max-w-sm glass-strong glass-blur p-6 overflow-y-auto animate-[slideIn_0.25s_ease]">
        <div className="flex items-start justify-between gap-3">
          <div>
            <p className="text-[11px] font-bold uppercase tracking-wider text-indigo-600">Guide</p>
            <h3 className="text-xl font-bold text-slate-900 mt-1">{g.title}</h3>
          </div>
          <button aria-label="Close guide" onClick={onClose} className="text-slate-400 hover:text-slate-700"><X className="h-5 w-5" /></button>
        </div>
        <p className="text-sm text-slate-600 mt-3">{g.what}</p>
        <ol className="mt-5 space-y-3">
          {g.steps.map((s, i) => (
            <li key={i} className="flex gap-3">
              <span className="flex-shrink-0 h-6 w-6 rounded-full glass-btn-primary text-xs font-bold flex items-center justify-center">{i + 1}</span>
              <span className="text-sm text-slate-700">{s}</span>
            </li>
          ))}
        </ol>
        {g.tip && <p className="mt-5 text-sm text-slate-700 glass rounded-xl p-3"><span className="font-semibold">Tip: </span>{g.tip}</p>}
        <Link to="/start-here" onClick={onClose} className="mt-6 glass-btn-ghost flex items-center justify-between px-4 py-3 rounded-xl text-sm font-semibold text-slate-800">
          <span className="flex items-center gap-2"><Compass className="h-4 w-4 text-indigo-600" /> Open the setup checklist</span>
          <ArrowRight className="h-4 w-4" />
        </Link>
      </aside>
    </div>
  );
};
