import React, { useState } from 'react';
import { SpotHeader } from '../components/spot/SpotHeader';
import { SpotTabs } from '../components/spot/SpotTabs';
import { SpotLocationCard } from '../components/spot/SpotLocationCard';
import { SpotFishList } from '../components/spot/SpotFishList';
import { SpotReviews } from '../components/spot/SpotReviews';
import { SpotActivity } from '../components/spot/SpotActivity';

export const SpotPage = () => {
  const [activeTab, setActiveTab] = useState('forecast');

  return (
    <div className="min-h-screen bg-[#0f172a] font-sans pb-10">
      <SpotHeader />
      <SpotTabs activeTab={activeTab} onTabChange={setActiveTab} />
      
      <div className="animate-in fade-in slide-in-from-bottom-4 duration-500">
        {activeTab === 'community' && (
          <div className="flex flex-col gap-2">
            {/* Karta lokalizacji na samej górze */}
            <SpotLocationCard />

            {/* Opinie pod lokalizacją */}
            <SpotReviews />
            
            {/* Lista ryb */}
            <SpotFishList />
          </div>
        )}

        {activeTab === 'forecast' && (
          <SpotActivity />
        )}
      </div>
    </div>
  );
};
