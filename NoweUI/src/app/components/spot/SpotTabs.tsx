import React from 'react';

interface SpotTabsProps {
  activeTab: string;
  onTabChange: (tab: string) => void;
}

export const SpotTabs = ({ activeTab, onTabChange }: SpotTabsProps) => {
  const tabs = [
    { id: 'forecast', label: 'Prognoza' },
    { id: 'community', label: 'Społeczność' },
  ];

  return (
    <div className="flex justify-center mt-6 mb-4">
      <div className="bg-[#1e293b]/80 p-1 rounded-full border border-white/5 backdrop-blur-sm relative">
        {/* Animated Background Indicator */}
        <div 
            className="absolute top-1 bottom-1 bg-gradient-to-r from-blue-600 to-blue-500 rounded-full transition-all duration-300 ease-out shadow-lg shadow-blue-900/40"
            style={{ 
                left: activeTab === 'forecast' ? '4px' : '50%',
                width: 'calc(50% - 4px)',
                transform: activeTab === 'community' ? 'translateX(0)' : 'translateX(0)' 
            }} 
        />

        <div className="flex relative z-10">
          {tabs.map((tab) => (
            <button
              key={tab.id}
              onClick={() => onTabChange(tab.id)}
              className={`px-8 py-2.5 rounded-full text-sm font-medium transition-colors duration-300 min-w-[120px] text-center ${
                activeTab === tab.id ? 'text-white' : 'text-slate-400 hover:text-white'
              }`}
            >
              {tab.label}
            </button>
          ))}
        </div>
      </div>
    </div>
  );
};
