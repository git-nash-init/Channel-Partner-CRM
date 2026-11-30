import React from 'react';

/** Single place to rename the product. */
export const BRAND = {
  name: 'BrokerDeck',
  tagline: 'The channel partner desk',
  pitch: 'Every lead called, every visit tagged, every rupee of brokerage chased.',
};

export const BrandMark: React.FC<{ className?: string }> = ({ className = 'h-9 w-9' }) => (
  <svg viewBox="0 0 40 40" className={className} aria-hidden="true">
    <defs>
      <linearGradient id="bd-g" x1="0" y1="0" x2="1" y2="1">
        <stop offset="0" stopColor="#6dd5f4" />
        <stop offset="1" stopColor="#14b8a6" />
      </linearGradient>
    </defs>
    <rect x="1.5" y="1.5" width="37" height="37" rx="11" fill="rgba(255,255,255,0.14)" stroke="rgba(255,255,255,0.45)" />
    <path d="M11 28V14l9-5 9 5v14" fill="none" stroke="url(#bd-g)" strokeWidth="2.6" strokeLinecap="round" strokeLinejoin="round" />
    <path d="M16 28v-7h8v7" fill="none" stroke="#fff" strokeWidth="2.4" strokeLinecap="round" strokeLinejoin="round" />
    <circle cx="20" cy="15.5" r="1.8" fill="#fff" />
  </svg>
);
