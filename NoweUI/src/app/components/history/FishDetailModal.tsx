import React from 'react';
import { ChevronLeft, Ruler, Weight, Trophy, MapPin, X } from 'lucide-react';
import { FishEntry } from './FishDexGrid';

interface FishDetailModalProps {
  fish: FishEntry;
  onClose: () => void;
}

export const FishDetailModal = ({ fish, onClose }: FishDetailModalProps) => {
  return (
    <div className="fixed inset-0 z-[100] bg-[#0B1121] animate-in slide-in-from-bottom duration-300 overflow-y-auto">
      {/* Header */}
      <div className="px-4 py-4 flex items-center justify-between sticky top-0 bg-[#0B1121]/90 backdrop-blur-md z-10 border-b border-white/5">
        <button 
          onClick={onClose}
          className="p-2 -ml-2 text-white hover:text-slate-300 transition-colors"
        >
          <ChevronLeft size={24} />
        </button>
        <span className="text-white font-bold text-lg">{fish.name}</span>
        <div className="w-10" /> {/* Spacer for centering */}
      </div>

      <div className="p-4 pb-20 flex flex-col gap-6">
        
        {/* Main Card */}
        <div className="bg-[#426BC2] rounded-[2.5rem] p-1 shadow-2xl overflow-hidden relative">
           <div className="bg-[#426BC2] p-5 pb-4">
              <div className="flex justify-between items-start">
                  <div>
                      <h1 className="text-2xl font-bold text-white">{fish.name}</h1>
                      <p className="text-blue-100 text-sm font-medium italic opacity-80">Esox lucius</p>
                  </div>
                  <div className="px-3 py-1 bg-white/10 rounded-full border border-white/10 text-xs font-bold text-white">
                      +2 XP
                  </div>
              </div>
           </div>
           
           <div className="rounded-[2.2rem] overflow-hidden aspect-[4/3] relative mx-1 mb-1">
               <img src={fish.image} className="w-full h-full object-cover" alt={fish.name} />
           </div>
        </div>

        {/* Stats Grid */}
        <div className="grid grid-cols-3 gap-3">
           <StatBox 
             icon={<Trophy size={18} />} 
             label="Złowione" 
             value={`${fish.caughtCount}×`} 
           />
           <StatBox 
             icon={<Ruler size={18} />} 
             label="Długość" 
             value={`${fish.maxLength} cm`} 
           />
           <StatBox 
             icon={<Weight size={18} />} 
             label="Waga" 
             value={`${fish.maxWeight} kg`} 
           />
        </div>

        {/* User Photos */}
        <div>
           <h3 className="text-white font-bold text-lg mb-4">Twoje zdjęcia</h3>
           <div className="grid grid-cols-3 gap-3">
               {[1, 2, 3, 4, 5, 6].map((i) => (
                   <div key={i} className="aspect-square rounded-2xl overflow-hidden bg-[#1F2B48] border border-white/5 relative group cursor-pointer">
                        <img 
                          src={`https://source.unsplash.com/random/400x400?fishing,fish&sig=${i}`} 
                          className="w-full h-full object-cover transition-transform group-hover:scale-110"
                          alt="User catch"
                        />
                        <div className="absolute inset-0 bg-black/20 opacity-0 group-hover:opacity-100 transition-opacity" />
                   </div>
               ))}
           </div>
        </div>

      </div>
    </div>
  );
};

const StatBox = ({ icon, label, value }: { icon: React.ReactNode, label: string, value: string }) => (
    <div className="bg-[#1F2B48] p-4 rounded-2xl border border-white/5 flex flex-col justify-between h-24 relative overflow-hidden group">
        <div className="flex items-center gap-2 text-[#5B8DEF] text-xs font-bold uppercase tracking-wide relative z-10">
            {icon}
            <span>{label}</span>
        </div>
        <div className="text-xl font-bold text-white relative z-10">
            {value}
        </div>
        {/* Glow effect */}
        <div className="absolute -bottom-4 -right-4 w-16 h-16 bg-[#426BC2]/20 blur-[20px] rounded-full group-hover:bg-[#426BC2]/30 transition-colors" />
    </div>
);
