import React, { useState } from 'react';
import { Bell, User, LayoutGrid, List } from 'lucide-react';
import { FishDexGrid, FishEntry } from '../components/history/FishDexGrid';
import { FishDetailModal } from '../components/history/FishDetailModal';
import { HistoryEntries } from '../components/history/HistoryEntries';
import { SessionDetailModal } from '../components/history/SessionDetailModal';
import { BottomNav } from '../components/layout/BottomNav';

interface HistoryPageProps {
    onNavigate: (page: string) => void;
}

export const HistoryPage = ({ onNavigate }: HistoryPageProps) => {
  const [activeTab, setActiveTab] = useState<'entries' | 'fishdex'>('entries');
  const [selectedFish, setSelectedFish] = useState<FishEntry | null>(null);
  const [selectedSession, setSelectedSession] = useState<any>(null);

  // Mock Data
  const fishList: FishEntry[] = [
      {
          id: '1',
          name: 'Okoń',
          image: 'https://images.unsplash.com/photo-1548685123-6e695d314842?auto=format&fit=crop&q=80&w=600',
          caughtCount: 15,
          maxLength: 222,
          maxWeight: 92.3
      },
      {
          id: '2',
          name: 'Szczupak',
          image: 'https://images.unsplash.com/photo-1580216738917-7401d90470b1?auto=format&fit=crop&q=80&w=600',
          caughtCount: 34,
          maxLength: 100,
          maxWeight: 86.4
      },
      {
          id: '3',
          name: 'Sandacz',
          image: 'https://images.unsplash.com/photo-1522069169874-c58ec4b76be5?auto=format&fit=crop&q=80&w=600',
          caughtCount: 3,
          maxLength: 78,
          maxWeight: 5.2
      },
      {
          id: '4',
          name: 'Leszcz',
          image: 'https://images.unsplash.com/photo-1599488615731-7e5c2823528c?auto=format&fit=crop&q=80&w=600',
          caughtCount: 8,
          maxLength: 55,
          maxWeight: 3.1
      }
  ];

  return (
    <div className="min-h-screen bg-[#0B1121] font-sans pb-24 text-white">
       {/* Header */}
       <div className="px-6 pt-14 pb-4 flex justify-between items-center sticky top-0 z-40 bg-[#0B1121]/90 backdrop-blur-sm">
         <h1 className="text-xl font-bold tracking-tight">Historia</h1>
         <div className="flex items-center gap-4">
             <button>
                 <Bell size={24} className="text-white/90" />
             </button>
             <button>
                 <User size={24} className="text-white/90" />
             </button>
         </div>
       </div>

       {/* Toggle Tabs */}
       <div className="px-4 mb-6">
           <div className="flex p-1 bg-[#1F2B48] rounded-2xl border border-white/5">
               <button 
                 onClick={() => setActiveTab('entries')}
                 className={`flex-1 py-3 rounded-xl text-sm font-bold transition-all ${activeTab === 'entries' ? 'bg-[#5B8DEF] text-white shadow-md' : 'text-slate-400 hover:text-slate-200'}`}
               >
                   Moje wpisy
               </button>
               <button 
                 onClick={() => setActiveTab('fishdex')}
                 className={`flex-1 py-3 rounded-xl text-sm font-bold transition-all ${activeTab === 'fishdex' ? 'bg-[#5B8DEF] text-white shadow-md' : 'text-slate-400 hover:text-slate-200'}`}
               >
                   FishDex
               </button>
           </div>
       </div>

       {/* Content */}
       <div className="px-4">
           {activeTab === 'fishdex' ? (
               <FishDexGrid 
                 fishList={fishList} 
                 onFishClick={setSelectedFish}
               />
           ) : (
               <HistoryEntries onSessionClick={setSelectedSession} />
           )}
       </div>
       
       {/* Modals */}
       {selectedSession && (
           <SessionDetailModal 
             session={selectedSession} 
             onClose={() => setSelectedSession(null)} 
           />
       )}
       {selectedFish && (
           <FishDetailModal 
             fish={selectedFish} 
             onClose={() => setSelectedFish(null)} 
           />
       )}

       <BottomNav activePage="history" onNavigate={onNavigate} />
    </div>
  );
};
