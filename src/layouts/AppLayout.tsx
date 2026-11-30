import React, { useState, useEffect } from 'react';
import { supabase } from '../services/supabaseClient';
import { NavLink, Outlet, useLocation, useNavigate } from 'react-router-dom';
import { useAuth } from '../hooks/useAuth';
import { useNotifications } from '../hooks/useNotifications';
import { useSidebarPins } from '../hooks/useSidebarPins';
import { useWhatsAppSentToast } from '../hooks/useWhatsAppSentToast';
import { QueryFailureOverlay } from '../components/QueryFailureOverlay';
import { GlobalSearch } from '../components/GlobalSearch';
import { canAccessBulkUploadPage } from '../utils/permissions';
import { notificationTarget } from '../utils/notificationRoutes';
import {
  LayoutDashboard,
  UserCheck,
  PhoneCall,
  MapPin,
  Building2,
  Home,
  CalendarCheck,
  CreditCard,
  Users,
  Megaphone,
  Briefcase,
  ClipboardCheck,
  Target,
  BarChart3,
  Settings,
  LogOut,
  User,
  Menu,
  X,
  Handshake,
  ChevronDown,
  Bell,
  Wallet,
  FileSpreadsheet,
  MessageSquare,
  Pin,
  PinOff,
  Trash2,
  Compass,
  PhoneForwarded,
  Zap,
  IndianRupee,
  Wrench,
  LifeBuoy
} from 'lucide-react';
import { BRAND, BrandMark } from '../config/brand';
import { GuideDrawer } from '../components/GuideDrawer';

export const AppLayout: React.FC = () => {
  const { user, profile, role, logout } = useAuth();
  const location = useLocation();
  const navigate = useNavigate();
  const [sidebarOpen, setSidebarOpen] = useState(true);
  // Separate from the desktop collapse toggle above -- on phones/tablets
  // the sidebar is an off-canvas drawer that's closed by default and
  // opened via the header's hamburger button, rather than the permanent
  // fixed-width column used at md+ widths.
  const [mobileSidebarOpen, setMobileSidebarOpen] = useState(false);
  const [userDropdownOpen, setUserDropdownOpen] = useState(false);
  const [notifDropdownOpen, setNotifDropdownOpen] = useState(false);
  const [guideOpen, setGuideOpen] = useState(false);
  const { notifications, unreadCount, markAsRead, markAllAsRead, deleteNotification, justArrived, dismissJustArrived } = useNotifications();
  const { pinnedPaths, togglePin } = useSidebarPins();

  // View-only accounts (read_only_users): full super-admin visibility, but
  // the database refuses every write. This just tells the person why a save
  // or delete they attempt gets rejected.
  const [isReadOnlyAccount, setIsReadOnlyAccount] = useState(false);
  useEffect(() => {
    if (!user?.id) { setIsReadOnlyAccount(false); return; }
    supabase.from('read_only_users').select('user_id').eq('user_id', user.id).maybeSingle()
      .then(({ data }) => setIsReadOnlyAccount(!!data));
  }, [user?.id]);
  const { toast: waSentToast, dismiss: dismissWaSent } = useWhatsAppSentToast();

  // Single click handler for both the bell dropdown and the "just arrived"
  // toast -- marks read, closes whichever UI is open, and navigates to the
  // record's page with a ?highlight= param the destination page picks up
  // (see useHighlightParam) to scroll/ring-highlight that specific row and
  // open its detail modal where one exists.
  const handleNotificationClick = (n: { id: string; related_entity: string | null; related_id: string | null }) => {
    markAsRead(n.id);
    setNotifDropdownOpen(false);
    dismissJustArrived();
    const target = notificationTarget(n, role);
    if (target) navigate(target);
  };

  // Channel Partner scoping: client's explicit requirement is that a CP
  // sees ONLY their own leads/bulk-assigned leads, bookings and brokerage
  // on those leads, and their own reports -- "nothing else". RLS is the
  // real data boundary (see migration scope_channel_partner_data_access),
  // but the sidebar previously showed a CP nearly every feature in the
  // app regardless -- Follow-ups, Site Visits, Projects, Inventory, the
  // full Channel Partners directory (every OTHER partner's info),
  // CP Outreach, Marketing, Attendance, Tasks were all visible with no
  // role restriction at all. hiddenForRoles closes that off at the nav
  // level to match what RLS now actually allows them to do something
  // useful with.
  // crm is a narrow, project-scoped role (Bookings view-only + Payments +
  // referral fee/payout visibility) -- everything else business-data-shaped
  // is hidden from it, same treatment channel_partner already gets above.
  // Bookings and Payments themselves are deliberately left open below.
  // Sections give the menu the shape of a brokerage's day: work the pipeline,
  // close and collect, look after the network, run the team.
  const navigationItems = [
    { group: 'Today', name: 'Command Deck', path: '/', icon: LayoutDashboard },
    { group: 'Today', name: 'Start Here', path: '/start-here', icon: Compass },
    { group: 'Pipeline', name: 'Buyer Leads', path: '/leads', icon: UserCheck, hiddenForRoles: ['crm'] },
    { group: 'Pipeline', name: 'Power Dialer', path: '/dialer', icon: PhoneForwarded, hiddenForRoles: ['channel_partner', 'crm'] },
    { group: 'Pipeline', name: 'Callbacks', path: '/follow-ups', icon: PhoneCall, hiddenForRoles: ['channel_partner', 'crm'] },
    { group: 'Pipeline', name: 'Visits & Tagging', path: '/site-visits', icon: MapPin, hiddenForRoles: ['crm'] },
    { group: 'Pipeline', name: 'Lead Imports', path: '/bulk-uploads', icon: FileSpreadsheet, isVisible: canAccessBulkUploadPage },
    { group: 'Pipeline', name: 'Lead Capture', path: '/lead-capture', icon: Zap, allowedRoles: ['super_admin', 'project_admin', 'site_head', 'marketing_head'] },
    { group: 'Deals & Money', name: 'Deals', path: '/bookings', icon: CalendarCheck },
    { group: 'Deals & Money', name: 'Brokerage Desk', path: '/brokerage', icon: IndianRupee, allowedRoles: ['super_admin', 'project_admin', 'site_head', 'crm'] },
    { group: 'Deals & Money', name: 'Buyer Collections', path: '/payments', icon: CreditCard, hiddenForRoles: ['presales', 'receptionist'] },
    { group: 'Deals & Money', name: 'My Expenses', path: '/expenses', icon: Wallet, allowedRoles: ['super_admin'] },
    { group: 'Supply', name: 'Developer Projects', path: '/projects', icon: Building2, hiddenForRoles: ['channel_partner', 'crm'] },
    { group: 'Supply', name: 'Unit Availability', path: '/inventory', icon: Home, hiddenForRoles: ['channel_partner', 'crm'] },
    { group: 'Network', name: 'Associate Partners', path: '/channel-partners', icon: Users, hiddenForRoles: ['channel_partner', 'crm'] },
    { group: 'Network', name: 'Partner Meets', path: '/cp-outreach', icon: Handshake, hiddenForRoles: ['channel_partner', 'closing_manager', 'presales', 'receptionist', 'crm'] },
    { group: 'Network', name: 'Campaigns', path: '/marketing', icon: Megaphone, hiddenForRoles: ['channel_partner', 'receptionist', 'crm'] },
    { group: 'Network', name: 'WhatsApp Log', path: '/whatsapp-messages', icon: MessageSquare, allowedRoles: ['super_admin'] },
    { group: 'Team', name: 'Punch In / Out', path: '/attendance', icon: ClipboardCheck, hiddenForRoles: ['channel_partner'] },
    { group: 'Team', name: 'Goals', path: '/targets', icon: Target, hiddenForRoles: ['channel_partner'] },
    { group: 'Team', name: 'Team', path: '/employees', icon: Briefcase, allowedRoles: ['super_admin'] },
    { group: 'Team', name: 'Insights', path: '/reports', icon: BarChart3 },
    { group: 'More', name: 'Toolkit', path: '/toolkit', icon: Wrench },
    { group: 'More', name: 'Preferences', path: '/settings', icon: Settings },
  ];

  const handleLogout = async () => {
    const { error } = await logout();
    if (!error) {
      navigate('/login');
    }
  };

  const getPageTitle = () => {
    const currentItem = navigationItems.find(item => item.path === location.pathname);
    return currentItem ? currentItem.name : BRAND.name;
  };

  // Convert role slug to a clean title case label (e.g. super_admin -> Super Admin)
  const formatRole = (roleStr: string | null) => {
    if (!roleStr) return 'User';
    return roleStr
      .split('_')
      .map(word => word.charAt(0).toUpperCase() + word.slice(1))
      .join(' ');
  };

  return (
    <div className="min-h-screen flex text-slate-800 font-sans">
      {/* Backdrop behind the mobile drawer -- tapping it closes the menu.
          Only ever rendered below md, and only while the drawer is open. */}
      {mobileSidebarOpen && (
        <div
          onClick={() => setMobileSidebarOpen(false)}
          className="fixed inset-0 z-20 bg-slate-900/50 md:hidden"
        />
      )}

      {/* LEFT SIDEBAR — a permanent collapsible column at md+ (unchanged
          desktop behavior), an off-canvas drawer below that: hidden by
          default, slid in from the left over the content when opened from
          the header's hamburger button. */}
      <aside
        className={`fixed top-0 bottom-0 left-0 z-30 flex flex-col w-64 glass-dark glass-blur text-slate-200 md:m-3 md:rounded-3xl transition-transform duration-300 md:z-20 md:transition-all ${
          mobileSidebarOpen ? 'translate-x-0' : '-translate-x-full'
        } md:translate-x-0 ${sidebarOpen ? 'md:w-64' : 'md:w-20'}`}
      >
        {/* Sidebar Header */}
        <div className="h-16 flex items-center justify-between px-4 border-b border-white/10">
          <div className="flex items-center space-x-3 overflow-hidden">
            <BrandMark className="h-9 w-9 flex-shrink-0" />
            {(sidebarOpen || mobileSidebarOpen) && (
              <span className="font-display font-bold text-lg text-white tracking-tight truncate md:inline">
                {BRAND.name}
              </span>
            )}
          </div>
          {/* Mobile close button */}
          <button
            onClick={() => setMobileSidebarOpen(false)}
            className="p-1 rounded-md text-slate-300 hover:text-white hover:bg-white/10 focus:outline-none transition-colors md:hidden"
          >
            <X className="h-5 w-5" />
          </button>
          {/* Desktop collapse toggle */}
          <button
            onClick={() => setSidebarOpen(!sidebarOpen)}
            className="hidden md:block p-1 rounded-md text-slate-300 hover:text-white hover:bg-white/10 focus:outline-none transition-colors"
          >
            {sidebarOpen ? <X className="h-5 w-5" /> : <Menu className="h-5 w-5" />}
          </button>
        </div>

        {/* Sidebar Navigation */}
        <nav className="flex-1 overflow-y-auto py-4 px-3 space-y-1">
          {(() => {
            const visibleItems = navigationItems.filter((item) => {
              if ('isVisible' in item && item.isVisible) {
                return item.isVisible(role);
              }
              return (!item.allowedRoles || (role && item.allowedRoles.includes(role))) &&
                     (!('hiddenForRoles' in item) || !role || !item.hiddenForRoles?.includes(role));
            });
            // Pinning only reorders items the role can already see -- it
            // never grants visibility, so this always filters from
            // visibleItems, never from the unfiltered navigationItems.
            const pinnedItems = visibleItems.filter((item) => pinnedPaths.has(item.path));
            const expanded = sidebarOpen || mobileSidebarOpen;

            const renderItem = (item: typeof visibleItems[number], inPinnedGroup: boolean) => {
              const Icon = item.icon;
              const isActive = location.pathname === item.path;
              const isPinned = pinnedPaths.has(item.path);
              return (
                <div key={`${inPinnedGroup ? 'pinned-' : ''}${item.name}`} className="relative group/navitem">
                  <NavLink
                    to={item.path}
                    onClick={() => setMobileSidebarOpen(false)}
                    data-tour={`nav-${item.path}`}
                    className={`nav-link flex items-center space-x-3 px-3 py-2 rounded-xl text-sm font-medium group ${
                      isActive ? 'nav-link-active' : 'text-slate-300 hover:text-white'
                    }`}
                  >
                    <Icon
                      className={`h-5 w-5 flex-shrink-0 transition-colors ${
                        isActive ? 'text-cyan-200' : 'text-slate-400 group-hover:text-white'
                      }`}
                    />
                    {expanded && <span className="truncate flex-1">{item.name}</span>}
                  </NavLink>
                  {expanded && (
                    <button
                      onClick={(e) => { e.preventDefault(); e.stopPropagation(); togglePin(item.path); }}
                      title={isPinned ? 'Unpin' : 'Pin to top'}
                      className={`absolute right-2 top-1/2 -translate-y-1/2 p-1 rounded-md text-slate-500 hover:text-amber-400 hover:bg-slate-700/60 transition-opacity ${
                        isPinned ? 'opacity-100 text-amber-400' : 'opacity-0 group-hover/navitem:opacity-100'
                      }`}
                    >
                      {isPinned ? <PinOff className="h-3.5 w-3.5" /> : <Pin className="h-3.5 w-3.5" />}
                    </button>
                  )}
                </div>
              );
            };

            return (
              <>
                {pinnedItems.length > 0 && (
                  <div className="mb-3 pb-3 border-b border-white/10 space-y-1">
                    {expanded && (
                      <p className="px-3 pb-1 text-[10px] font-bold uppercase tracking-wider text-slate-500">Pinned</p>
                    )}
                    {pinnedItems.map((item) => renderItem(item, true))}
                  </div>
                )}
                <div className="space-y-1">
                  {visibleItems.map((item, i) => (
                    <React.Fragment key={item.path}>
                      {expanded && (i === 0 || visibleItems[i - 1].group !== item.group) && (
                        <p className="px-3 pt-3 pb-1 text-[10px] font-bold uppercase tracking-[0.14em] text-cyan-200/60">{item.group}</p>
                      )}
                      {renderItem(item, false)}
                    </React.Fragment>
                  ))}
                </div>
              </>
            );
          })()}
        </nav>

        {/* Sidebar Footer */}
        <div className="p-3 border-t border-white/10">
          <button
            onClick={handleLogout}
            className="w-full flex items-center space-x-3 px-3 py-2.5 rounded-lg text-sm font-medium text-slate-400 hover:bg-rose-950/30 hover:text-rose-400 transition-colors focus:outline-none"
          >
            <LogOut className="h-5 w-5 flex-shrink-0 text-slate-400 group-hover:text-rose-400" />
            {(sidebarOpen || mobileSidebarOpen) && <span>Sign Out</span>}
          </button>
        </div>
      </aside>

      {/* RIGHT CONTENT WORKSPACE -- full width on mobile (the sidebar is an
          overlay drawer there, not a permanent column), the usual
          collapsible left padding at md+. */}
      <div
        className={`flex-1 flex flex-col min-h-screen transition-all duration-300 pl-0 ${
          sidebarOpen ? 'md:pl-[17.5rem]' : 'md:pl-[6.5rem]'
        }`}
      >
        {isReadOnlyAccount && (
          <div className="bg-amber-50 border-b border-amber-200 text-amber-800 text-xs font-semibold px-4 py-1.5 text-center">
            View-only account — you can browse everything, but changes (add, edit, delete) are not saved.
          </div>
        )}

        {/* TOP HEADER */}
        <header className="h-16 glass-strong md:mt-3 md:mr-3 md:rounded-2xl flex items-center justify-between px-3 sm:px-6 sticky top-0 md:top-3 z-10 gap-2">
          {/* Header Title / Search */}
          <div className="flex items-center space-x-2 sm:space-x-4 min-w-0">
            {/* Mobile hamburger -- opens the off-canvas sidebar drawer */}
            <button
              onClick={() => setMobileSidebarOpen(true)}
              className="p-1.5 -ml-1 rounded-md text-slate-500 hover:text-slate-800 hover:bg-slate-100 focus:outline-none transition-colors md:hidden"
            >
              <Menu className="h-5 w-5" />
            </button>
            <h1 className="text-base sm:text-xl font-bold text-slate-900 tracking-tight truncate">
              {getPageTitle()}
            </h1>
            <GlobalSearch />
          </div>

          {/* Header Actions & Profile */}
          <div className="flex items-center space-x-2 sm:space-x-4 flex-shrink-0">
            <button
              onClick={() => setGuideOpen(true)}
              data-tour="help"
              className="glass-btn-ghost hidden sm:flex items-center gap-1.5 px-3 py-1.5 rounded-full text-xs font-semibold text-slate-700"
            >
              <LifeBuoy className="h-4 w-4 text-indigo-600" /> Guide me
            </button>
            {/* Notifications */}
            <div className="relative">
              <button
                onClick={() => setNotifDropdownOpen(!notifDropdownOpen)}
                className="p-1.5 rounded-full text-slate-400 hover:text-slate-600 hover:bg-slate-100 focus:outline-none transition-colors relative"
              >
                <Bell className="h-5 w-5" />
                {unreadCount > 0 && (
                  <span className="absolute top-0.5 right-0.5 min-w-[16px] h-4 px-1 flex items-center justify-center bg-rose-500 text-white text-[9px] font-bold rounded-full">
                    {unreadCount > 9 ? '9+' : unreadCount}
                  </span>
                )}
              </button>

              {notifDropdownOpen && (
                <>
                  <div onClick={() => setNotifDropdownOpen(false)} className="fixed inset-0 z-30 cursor-default" />
                  <div className="absolute right-0 mt-2 w-80 bg-white border border-slate-200 rounded-xl shadow-lg py-1.5 z-40 max-h-[420px] overflow-y-auto">
                    <div className="px-4 py-2 border-b border-slate-100 flex items-center justify-between">
                      <p className="text-xs text-slate-400 font-medium uppercase">Notifications</p>
                      {unreadCount > 0 && (
                        <button onClick={markAllAsRead} className="text-xxs text-indigo-600 font-semibold hover:underline">
                          Mark all read
                        </button>
                      )}
                    </div>
                    {notifications.length === 0 ? (
                      <p className="px-4 py-6 text-center text-xs text-slate-400 italic">No notifications yet.</p>
                    ) : (
                      notifications.map((n) => (
                        <div
                          key={n.id}
                          className={`group/notif relative w-full border-b border-slate-50 last:border-0 hover:bg-slate-50 transition-colors ${n.is_read ? 'opacity-60' : ''}`}
                        >
                          <button
                            onClick={() => handleNotificationClick(n)}
                            className="w-full text-left px-4 py-2.5 pr-9"
                          >
                            <div className="flex items-start gap-2">
                              {!n.is_read && <span className="w-1.5 h-1.5 rounded-full bg-indigo-600 mt-1.5 flex-shrink-0" />}
                              <div className="min-w-0">
                                <p className="text-xs font-semibold text-slate-800 truncate">{n.title}</p>
                                <p className="text-xxs text-slate-500 mt-0.5 line-clamp-2">{n.message}</p>
                                <p className="text-[10px] text-slate-350 mt-1">{new Date(n.created_at).toLocaleString('en-IN')}</p>
                              </div>
                            </div>
                          </button>
                          <button
                            onClick={(e) => { e.stopPropagation(); deleteNotification(n.id); }}
                            title="Delete"
                            className="absolute right-2.5 top-1/2 -translate-y-1/2 p-1 rounded-md text-slate-300 hover:text-rose-500 hover:bg-rose-50 opacity-0 group-hover/notif:opacity-100 transition-opacity"
                          >
                            <Trash2 className="h-3.5 w-3.5" />
                          </button>
                        </div>
                      ))
                    )}
                  </div>
                </>
              )}
            </div>

            {/* Profile Dropdown */}
            <div className="relative">
              <button
                onClick={() => setUserDropdownOpen(!userDropdownOpen)}
                className="flex items-center space-x-3 p-1.5 rounded-lg hover:bg-slate-100 focus:outline-none transition-colors"
              >
                {profile?.avatar_url ? (
                  <img
                    src={profile.avatar_url}
                    alt={profile.full_name || 'User'}
                    className="w-8 h-8 rounded-full border border-slate-200 object-cover"
                  />
                ) : (
                  <div className="w-8 h-8 rounded-full bg-indigo-100 text-indigo-700 font-bold flex items-center justify-center border border-indigo-200">
                    {profile?.full_name?.charAt(0).toUpperCase() || 'U'}
                  </div>
                )}
                <div className="hidden sm:block text-left">
                  <div className="text-sm font-semibold text-slate-900 truncate max-w-[150px]">
                    {profile?.full_name || 'System User'}
                  </div>
                  <div className="text-xs text-slate-500 font-medium tracking-wide uppercase">
                    {formatRole(role)}
                  </div>
                </div>
                <ChevronDown className="h-4 w-4 text-slate-400" />
              </button>

              {userDropdownOpen && (
                <>
                  <div
                    onClick={() => setUserDropdownOpen(false)}
                    className="fixed inset-0 z-30 cursor-default"
                  />
                  <div className="absolute right-0 mt-2 w-56 bg-white border border-slate-200 rounded-xl shadow-lg py-1.5 z-40 animate-in fade-in slide-in-from-top-2 duration-100">
                    <div className="px-4 py-2 border-b border-slate-100">
                      <p className="text-xs text-slate-400 font-medium uppercase">Logged in as</p>
                      <p className="text-sm font-semibold text-slate-800 truncate">{profile?.email}</p>
                    </div>
                    
                    <button
                      onClick={() => {
                        setUserDropdownOpen(false);
                        navigate('/settings');
                      }}
                      className="w-full flex items-center space-x-2.5 px-4 py-2 text-sm text-slate-700 hover:bg-slate-100 transition-colors text-left"
                    >
                      <User className="h-4 w-4 text-slate-400" />
                      <span>My Profile Settings</span>
                    </button>
                    
                    <button
                      onClick={() => {
                        setUserDropdownOpen(false);
                        handleLogout();
                      }}
                      className="w-full flex items-center space-x-2.5 px-4 py-2 text-sm text-rose-600 hover:bg-rose-50 transition-colors text-left border-t border-slate-100"
                    >
                      <LogOut className="h-4 w-4 text-rose-500" />
                      <span>Sign Out</span>
                    </button>
                  </div>
                </>
              )}
            </div>
          </div>
        </header>

        {/* MAIN VIEWPORT */}
        <main className="flex-1 p-3 sm:p-6 overflow-y-auto overflow-x-hidden">
          <Outlet />
        </main>
      </div>
      <QueryFailureOverlay />
      <GuideDrawer open={guideOpen} onClose={() => setGuideOpen(false)} path={location.pathname} />

      {/* Existing notification toast — bottom-centre */}
      {justArrived && (
        <div
          onClick={() => handleNotificationClick(justArrived)}
          className="fixed bottom-6 left-1/2 -translate-x-1/2 z-[80] bg-slate-900 text-white px-5 py-3 rounded-xl shadow-2xl flex items-center gap-3 animate-in fade-in slide-in-from-bottom-4 duration-200 cursor-pointer"
        >
          <Bell className="h-4 w-4 text-indigo-400 flex-shrink-0" />
          <div className="text-sm">
            <p className="font-semibold">{justArrived.title}</p>
            <p className="text-slate-300 text-xs">{justArrived.message}</p>
          </div>
          <button 
            onClick={(e) => {
              e.stopPropagation();
              dismissJustArrived();
            }} 
            className="ml-2 text-slate-400 hover:text-white"
          >
            <X className="h-3.5 w-3.5" />
          </button>
        </div>
      )}

      {/* WhatsApp message delivered toast — bottom-right */}
      {waSentToast && (
        <div className="fixed bottom-6 right-6 z-[80] max-w-xs w-full animate-in fade-in slide-in-from-bottom-4 duration-200">
          <div className="bg-white border border-emerald-200 rounded-2xl shadow-2xl overflow-hidden">
            {/* Green header bar */}
            <div className="bg-emerald-500 px-4 py-2.5 flex items-center gap-2">
              <span className="text-lg leading-none">✅</span>
              <span className="text-white font-bold text-sm tracking-tight">WhatsApp Message Sent</span>
              <button
                onClick={dismissWaSent}
                className="ml-auto text-emerald-100 hover:text-white transition-colors"
              >
                <X className="h-4 w-4" />
              </button>
            </div>
            {/* Body */}
            <div className="px-4 py-3 space-y-1">
              {waSentToast.to_phone && (
                <p className="text-xs text-slate-500">
                  <span className="font-semibold text-slate-700">To: </span>
                  +{waSentToast.to_phone}
                </p>
              )}
              {waSentToast.message && (
                <p className="text-xs text-slate-600 line-clamp-2 italic">
                  &ldquo;{waSentToast.message.slice(0, 100)}{waSentToast.message.length > 100 ? '…' : ''}&rdquo;
                </p>
              )}
              <p className="text-[10px] text-slate-400 pt-0.5">Delivered by WhatsApp Gateway · {new Date().toLocaleTimeString('en-IN')}</p>
            </div>
            {/* Auto-dismiss progress bar */}
            <div className="h-1 bg-emerald-100">
              <div className="h-1 bg-emerald-400 animate-[shrink_5s_linear_forwards]" style={{ transformOrigin: 'left' }} />
            </div>
          </div>
        </div>
      )}
    </div>
  );
};
