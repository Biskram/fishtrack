import React from 'react';
import { Ruler, Weight } from 'lucide-react';

export interface FishEntry {
  id: string;
  name: string;
  image: string;
  caughtCount: number;
  maxLength: number;
  maxWeight: number;
}

interface FishDexGridProps {
  fishList: FishEntry[];
  onFishClick: (fish: FishEntry) => void;
}

export const FishDexGrid = ({ fishList, onFishClick }: FishDexGridProps) => {
  const totalFish = 12; // Example total
  const caughtFish = fishList.length;
  const progress = (caughtFish / totalFish) * 100;

  return (
    <div className="flex flex-col gap-6">
      {/* Progress Card */}
      <div className="bg-[#426BC2] rounded-[2.5rem] p-6 shadow-2xl shadow-blue-900/20 relative overflow-hidden">
        <div className="relative z-10">
          <div className="flex justify-between items-center mb-6 text-white">
            <h3 className="font-bold text-lg">Postęp kolekcji</h3>
            <div className="px-4 py-1.5 bg-[#2A4A8F] rounded-full text-xs font-bold text-white shadow-inner border border-white/5">
                {caughtFish} / {totalFish}
            </div>
          </div>
          
          <div className="h-3 w-full bg-[#2A4A8F] rounded-full overflow-hidden mb-2">
             <div 
               className="h-full bg-gradient-to-r from-white/60 via-white to-white rounded-full shadow-[0_0_15px_rgba(255,255,255,0.6)] transition-all duration-500 ease-out"
               style={{ width: `${progress}%` }}
             />
          </div>
          <p className="text-blue-100 text-sm font-medium text-right">{Math.round(progress)}% odkryte</p>
        </div>
        
        {/* Background Decoration */}
        <div className="absolute -top-24 -right-24 w-64 h-64 bg-white/10 blur-[80px] rounded-full pointer-events-none" />
        <div className="absolute bottom-0 left-0 w-full h-32 bg-gradient-to-t from-[#2A4A8F] to-transparent pointer-events-none opacity-50" />
      </div>

      {/* Grid */}
      <div className="grid grid-cols-2 gap-4">
        {fishList.map((fish) => (
          <div 
            key={fish.id}
            onClick={() => onFishClick(fish)}
            className="aspect-[3/4] rounded-[2rem] overflow-hidden relative cursor-pointer group shadow-lg border border-white/5 bg-[#1F2B48] ring-1 ring-white/5"
          >
            <img 
              src={fish.image} 
              alt={fish.name}
              className="w-full h-full object-cover transition-transform duration-700 ease-out group-hover:scale-110"
            />
            
            {/* Dark Gradient Overlay for Readability */}
            <div className="absolute inset-0 bg-gradient-to-t from-[#0B1121] via-[#0B1121]/20 to-transparent opacity-90" />
            
            {/* Top Right: Count Badge */}
            <div className="absolute top-3 right-3 bg-black/30 backdrop-blur-md px-2.5 py-1 rounded-full border border-white/10 flex items-center gap-1 shadow-sm">
               <span className="text-[10px] text-blue-200 font-bold uppercase tracking-wider opacity-80">Łowiony</span>
               <span className="text-xs font-bold text-white">{fish.caughtCount}×</span>
            </div>

            {/* Bottom Content */}
            <div className="absolute bottom-0 inset-x-0 p-5 flex flex-col gap-3">
              {/* Name */}
              <h4 className="text-2xl font-bold text-white leading-none tracking-tight drop-shadow-md">{fish.name}</h4>
              
              {/* Stats Pills */}
              <div className="flex gap-2">
                 <div className="flex items-center gap-1.5 bg-white/10 backdrop-blur-md px-2.5 py-1.5 rounded-lg border border-white/5 hover:bg-white/20 transition-colors">
                    <Ruler size={14} className="text-blue-300" />
                    <span className="text-xs font-bold text-white/90">{fish.maxLength} cm</span>
                 </div>
                 <div className="flex items-center gap-1.5 bg-white/10 backdrop-blur-md px-2.5 py-1.5 rounded-lg border border-white/5 hover:bg-white/20 transition-colors">
                    <Weight size={14} className="text-blue-300" />
                    <span className="text-xs font-bold text-white/90">{fish.maxWeight} kg</span>
                 </div>
              </div>
            </div>
          </div>
        ))}
      </div>
    </div>
  );
};
