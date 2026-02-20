import React from 'react';
import { HomeSpotCard } from '../components/home/HomeSpotCard';
import { HomeQuestCard } from '../components/home/HomeQuestCard';
import { HomeRecommendedSpotCard } from '../components/home/HomeRecommendedSpotCard';
import { Bell, User, Plus } from 'lucide-react';
import { BottomNav } from '../components/layout/BottomNav';

export const HomePage = ({ onNavigate }: { onNavigate: (page: string) => void }) => {
  return (
    <div className="min-h-screen bg-[#0B1121] font-sans pb-28 text-white">
      
      {/* 1. Top Bar */}
      <div className="px-6 pt-14 pb-4 flex justify-between items-center sticky top-0 z-40 bg-[#0B1121]/90 backdrop-blur-md border-b border-white/5">
         <h1 className="text-xl font-bold tracking-tight">FishTrack</h1>
         <div className="flex items-center gap-4">
             <button className="relative">
                 <Bell size={24} className="text-white/90 hover:text-white transition-colors" />
                 <span className="absolute -top-1 -right-0.5 w-2.5 h-2.5 bg-red-500 rounded-full border-2 border-[#0B1121]" />
             </button>
             <button onClick={() => onNavigate('profile')}>
                 <User size={24} className="text-white/90 hover:text-white transition-colors" />
             </button>
         </div>
      </div>

      <div className="px-4 mt-6 flex flex-col gap-8">
          
          {/* 2. Gamification Card (Collapsible) */}
          <HomeQuestCard />

          {/* 3. Your Spots Section */}
          <div>
              <h2 className="text-lg font-bold text-white mb-4 px-2 flex items-center gap-2">
                  Twoje miejscówki
                  <span className="text-xs font-normal text-slate-400 bg-white/5 px-2 py-0.5 rounded-full">2</span>
              </h2>
              
              <div className="flex flex-col gap-4">
                  <HomeSpotCard 
                    name="Kanał Żerański" 
                    onClick={() => onNavigate('spot')}
                  />
                  <HomeSpotCard 
                    name="Zalew Zegrzyński" 
                    onClick={() => onNavigate('spot')}
                  />
                  
                  {/* "Nice Plus" Add Spot Button */}
                  <button className="w-full py-4 rounded-[2rem] border-2 border-dashed border-[#426BC2]/50 hover:border-[#426BC2] bg-[#426BC2]/5 hover:bg-[#426BC2]/10 transition-all flex items-center justify-center gap-2 group cursor-pointer active:scale-[0.99]">
                      <div className="w-8 h-8 rounded-full bg-[#426BC2] flex items-center justify-center group-hover:scale-110 transition-transform shadow-lg shadow-blue-900/40">
                          <Plus size={20} className="text-white" />
                      </div>
                      <span className="text-sm font-bold text-[#426BC2]">Dodaj nową miejscówkę</span>
                  </button>
              </div>
          </div>

          {/* 4. Recommended Spots */}
          <div className="mb-4">
               <div className="flex justify-between items-end mb-4 px-2">
                   <div>
                       <h2 className="text-lg font-bold text-white">Polecane w okolicy</h2>
                       <p className="text-xs text-slate-400 mt-0.5">Najlepsze łowiska w promieniu 20km</p>
                   </div>
                   <button className="text-xs font-bold text-[#426BC2]">Zobacz wszystkie</button>
               </div>

               <div className="flex gap-4 overflow-x-auto pb-4 -mx-4 px-4 scrollbar-hide snap-x">
                   <HomeRecommendedSpotCard 
                      name="Jezioro Czerniakowskie"
                      distance="4.2 km"
                      rating={4.8}
                      image="https://images.unsplash.com/photo-1580216738917-7401d90470b1?auto=format&fit=crop&q=80&w=400"
                   />
                   <HomeRecommendedSpotCard 
                      name="Wisła (Most Północny)"
                      distance="8.5 km"
                      rating={4.5}
                      image="https://images.unsplash.com/photo-1548685123-6e695d314842?auto=format&fit=crop&q=80&w=400"
                   />
                   <HomeRecommendedSpotCard 
                      name="Glinianki Szczęśliwickie"
                      distance="12 km"
                      rating={4.2}
                      image="https://images.unsplash.com/photo-1599488615731-7e5c2823528c?auto=format&fit=crop&q=80&w=400"
                   />
               </div>
          </div>

      </div>

      <BottomNav activePage="home" onNavigate={onNavigate} />
    </div>
  );
};
