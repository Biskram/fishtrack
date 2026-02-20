import React, { useState } from 'react';
import { TrendingUp, ChevronDown, Trophy, X, Camera, CircleDot, Lock, Sparkles, User } from 'lucide-react';
import { motion, AnimatePresence } from 'motion/react';

// --- Types ---
interface Bait {
  name: string;
  rank: number;
  effectiveness: number; // 0-100
}

interface FishSpecies {
  id: string;
  name: string;
  method: string;
  color: string;
  baits: Bait[];
  photos: string[]; // URLs of user catches
  avatar: string; // Fish avatar image
}

// --- Photo Modal Component ---
const PhotoGalleryModal = ({ fish, isOpen, onClose }: { fish: FishSpecies | null, isOpen: boolean, onClose: () => void }) => {
  if (!isOpen || !fish) return null;

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-black/95 backdrop-blur-md animate-in fade-in duration-200">
      <button 
        onClick={onClose}
        className="absolute top-4 right-4 p-3 bg-white/10 hover:bg-white/20 rounded-full text-white transition-colors z-50"
      >
        <X size={24} />
      </button>

      <div className="w-full max-w-3xl bg-[#1F2B48] rounded-[2rem] overflow-hidden border border-white/10 shadow-2xl flex flex-col max-h-[85vh]">
         <div className="p-5 border-b border-white/5 flex justify-between items-center bg-[#0B1121]">
             <div>
                <h3 className="text-white font-bold text-xl tracking-tight">{fish.name}</h3>
                <p className="text-slate-400 text-xs font-medium mt-0.5">Galeria zdobyczy użytkowników</p>
             </div>
         </div>
         
         <div className="p-5 overflow-y-auto grid grid-cols-2 md:grid-cols-3 gap-3 custom-scrollbar bg-[#0B1121]">
            {fish.photos.map((photo, i) => (
                <div key={i} className="group relative aspect-[4/5] rounded-2xl overflow-hidden cursor-pointer shadow-lg bg-[#1F2B48]">
                    <img src={photo} alt={`Catch ${i}`} className="w-full h-full object-cover transition-transform duration-700 group-hover:scale-110" />
                    <div className="absolute inset-0 bg-gradient-to-t from-black/90 via-black/20 to-transparent opacity-0 group-hover:opacity-100 transition-opacity duration-300 flex flex-col justify-end p-4">
                        <div className="flex items-center gap-2 text-xs text-white font-bold mb-1">
                            <UserAvatar index={i} /> 
                            <span>Wędkarz {i + 10}</span>
                        </div>
                    </div>
                </div>
            ))}
         </div>
      </div>
    </div>
  );
};

const UserAvatar = ({ index }: { index: number }) => (
    <div className={`w-6 h-6 rounded-full flex items-center justify-center text-[9px] font-bold text-white shadow-sm border border-white/10`} 
         style={{ backgroundColor: ['#3b82f6', '#10b981', '#f59e0b', '#8b5cf6'][index % 4] }}>
        {String.fromCharCode(65 + index)}
    </div>
);

// --- Main Fish Card Component ---
const FishCard = ({ fish, onOpenGallery }: { fish: FishSpecies, onOpenGallery: () => void }) => {
  const [isBaitsUnlocked, setIsBaitsUnlocked] = useState(false);
  const [isBaitsExpanded, setIsBaitsExpanded] = useState(false);

  return (
    <div className="bg-[#1F2B48] border border-white/5 rounded-[24px] p-5 relative overflow-hidden transition-all h-full flex flex-col shadow-lg">
       
       <div className="flex flex-col gap-5 h-full">
          
          {/* Top Row: Info & Main Stats */}
          <div className="flex items-center gap-5">
              {/* Avatar */}
              <div className="w-20 h-20 rounded-2xl overflow-hidden shadow-2xl border border-white/10 shrink-0 relative bg-[#0B1121]">
                  <img src={fish.avatar} alt={fish.name} className="w-full h-full object-cover" />
                  <div className="absolute bottom-0 inset-x-0 h-2/3 bg-gradient-to-t from-black/90 to-transparent" />
                  <div className="absolute bottom-2 left-0 right-0 text-center text-[10px] font-bold text-white uppercase tracking-wider text-shadow-sm">
                      {fish.method}
                  </div>
              </div>

              {/* Main Info */}
              <div className="flex-1 min-w-0">
                  <h3 className="text-2xl font-bold text-white leading-tight mb-1">{fish.name}</h3>
                  <div className="flex items-center gap-2 mt-2">
                      <span className="px-2 py-0.5 rounded-md bg-white/5 border border-white/10 text-[10px] font-bold text-slate-400 uppercase">
                          Aktywność: Wysoka
                      </span>
                  </div>
              </div>
          </div>

          <div className="h-px w-full bg-gradient-to-r from-transparent via-white/10 to-transparent" />

          {/* Content Grid */}
          <div className="flex-1 flex flex-col gap-6">
              
              {/* Baits Section */}
              <div className="flex flex-col gap-3 relative flex-1">
                  <div className="flex items-center justify-between">
                      <h4 className="text-xs font-bold text-slate-400 uppercase tracking-wider flex items-center gap-1.5">
                          <TrendingUp size={14} className="text-amber-400" />
                          Skuteczne przynęty
                      </h4>
                  </div>
                  
                  {/* Blurred/Locked State Container */}
                  <div className="relative rounded-2xl overflow-hidden min-h-[60px]">
                      {!isBaitsUnlocked && (
                          <div className="absolute inset-0 z-20 flex flex-col items-center justify-center bg-[#0B1121]/80 backdrop-blur-sm border border-white/10 transition-all rounded-2xl">
                              <button 
                                onClick={() => setIsBaitsUnlocked(true)}
                                className="group/btn relative overflow-hidden bg-blue-600 hover:bg-blue-500 text-white text-xs font-bold px-5 py-2.5 rounded-xl shadow-xl flex items-center gap-2 transition-all transform hover:scale-105 active:scale-95"
                              >
                                  <Sparkles size={14} className="text-yellow-300" />
                                  <span>Odkryj przynęty</span>
                              </button>
                          </div>
                      )}

                      <div className={`transition-all duration-500 ${!isBaitsUnlocked ? 'opacity-30 blur-sm scale-95 pointer-events-none' : 'opacity-100 scale-100'}`}>
                           {/* Top Bait */}
                          <div className="flex items-center justify-between p-3 rounded-xl bg-[#0B1121] border border-white/5 cursor-pointer hover:border-amber-500/30 transition-all group/bait"
                               onClick={() => isBaitsUnlocked && setIsBaitsExpanded(!isBaitsExpanded)}>
                              <div className="flex items-center gap-3 overflow-hidden">
                                  <div className="w-6 h-6 rounded-full bg-gradient-to-br from-amber-400 to-amber-600 text-[#0B1121] flex items-center justify-center text-xs font-bold shadow-lg shadow-amber-500/20 group-hover/bait:scale-110 transition-transform">
                                      1
                                  </div>
                                  <span className="text-sm text-slate-200 font-bold truncate group-hover/bait:text-amber-400 transition-colors">{fish.baits[0].name}</span>
                              </div>
                              {fish.baits.length > 1 && (
                                  <div className={`w-6 h-6 rounded-full bg-white/5 flex items-center justify-center text-slate-400 transition-transform duration-300 ${isBaitsExpanded ? 'rotate-180 bg-white/10 text-white' : ''}`}>
                                      <ChevronDown size={14} />
                                  </div>
                              )}
                          </div>

                          {/* Expanded Baits */}
                          <AnimatePresence>
                            {(isBaitsExpanded || !isBaitsUnlocked) && ( 
                                <motion.div 
                                    initial={isBaitsUnlocked ? { height: 0, opacity: 0 } : { height: 'auto', opacity: 1 }}
                                    animate={{ height: 'auto', opacity: 1 }}
                                    exit={{ height: 0, opacity: 0 }}
                                    className="flex flex-col gap-2 overflow-hidden mt-2 pl-2"
                                >
                                    {fish.baits.slice(1).map((bait, idx) => (
                                        <div key={idx} className="flex items-center gap-3 p-2.5 rounded-xl bg-[#0B1121]/40 border border-white/5 hover:bg-[#0B1121]/60 transition-colors">
                                            <div className="w-5 h-5 rounded-full bg-slate-700/50 text-slate-400 flex items-center justify-center text-[10px] font-bold shrink-0 border border-white/5">
                                                {bait.rank}
                                            </div>
                                            <span className="text-xs text-slate-300 font-medium truncate flex-1">{bait.name}</span>
                                            <div className="w-16 h-1.5 bg-black/20 rounded-full overflow-hidden">
                                                <div className="h-full bg-gradient-to-r from-emerald-600 to-emerald-400 rounded-full" style={{ width: `${bait.effectiveness}%` }} />
                                            </div>
                                        </div>
                                    ))}
                                </motion.div>
                            )}
                          </AnimatePresence>
                      </div>
                  </div>
              </div>

              {/* Photos Section */}
              <div className="flex flex-col mt-auto">
                  <div className="flex items-center justify-between mb-3">
                       <h4 className="text-xs font-bold text-slate-400 uppercase tracking-wider flex items-center gap-1.5">
                          <Camera size={14} className="text-blue-400" />
                          Zdjęcia
                       </h4>
                       <button onClick={onOpenGallery} className="text-[10px] text-blue-400 hover:text-blue-300 font-bold hover:underline">
                           Więcej
                       </button>
                  </div>
                  
                  <div className="flex gap-3 overflow-x-auto pb-1 scrollbar-hide">
                      {fish.photos.slice(0, 3).map((photo, i) => (
                          <div 
                            key={i} 
                            onClick={onOpenGallery}
                            className="relative w-16 h-16 rounded-xl overflow-hidden cursor-pointer border border-white/10 shrink-0 group/photo shadow-lg bg-[#0B1121]"
                          >
                              <img src={photo} className="w-full h-full object-cover transition-transform duration-500 group-hover/photo:scale-110" />
                          </div>
                      ))}
                  </div>
              </div>
          </div>

       </div>
    </div>
  );
}


export const SpotFishList = () => {
  const [selectedFish, setSelectedFish] = useState<FishSpecies | null>(null);

  const fishes: FishSpecies[] = [
    { 
      id: 'pike',
      name: "Szczupak", 
      method: "Spinning",
      color: '#10b981', 
      baits: [
          { name: "Wobler łamany 12cm", rank: 1, effectiveness: 85 },
          { name: "Obrotówka nr 4", rank: 2, effectiveness: 60 },
          { name: "Żywiec (Płoć)", rank: 3, effectiveness: 45 }
      ],
      photos: [
          "https://images.unsplash.com/photo-1548685123-6e695d314842?auto=format&fit=crop&q=80&w=400",
          "https://images.unsplash.com/photo-1627822016656-f036b4bd1a9f?auto=format&fit=crop&q=80&w=400",
          "https://images.unsplash.com/photo-1516968132801-702334812a32?auto=format&fit=crop&q=80&w=400",
          "https://images.unsplash.com/photo-1544551763-77ef2d0cfc6c?auto=format&fit=crop&q=80&w=400"
      ],
      avatar: "https://images.unsplash.com/photo-1580216738917-7401d90470b1?auto=format&fit=crop&q=80&w=200"
    },
    { 
      id: 'zander',
      name: "Sandacz", 
      method: "Opad",
      color: '#8b5cf6', 
      baits: [
          { name: "Kogut 15g", rank: 1, effectiveness: 90 },
          { name: "Jaskółka seledyn", rank: 2, effectiveness: 85 },
          { name: "Martwa rybka", rank: 3, effectiveness: 50 }
      ],
      photos: [
         "https://images.unsplash.com/photo-1516641396056-0ce60a85184e?auto=format&fit=crop&q=80&w=400",
         "https://images.unsplash.com/photo-1620021376180-205161048450?auto=format&fit=crop&q=80&w=400"
      ],
      avatar: "https://images.unsplash.com/photo-1522069169874-c58ec4b76be5?auto=format&fit=crop&q=80&w=200"
    },
    { 
      id: 'perch',
      name: "Okoń", 
      method: "Boczny trok",
      color: '#f59e0b', 
      baits: [
          { name: "Czerwony robak", rank: 1, effectiveness: 92 },
          { name: "Twister fiolet", rank: 2, effectiveness: 78 },
          { name: "Mała obrotówka", rank: 3, effectiveness: 50 }
      ],
      photos: [
         "https://images.unsplash.com/photo-1693560110237-b13d54116443?auto=format&fit=crop&q=80&w=400",
         "https://images.unsplash.com/photo-1516641396056-0ce60a85184e?auto=format&fit=crop&q=80&w=400",
         "https://images.unsplash.com/photo-1522069169874-c58ec4b76be5?auto=format&fit=crop&q=80&w=400"
      ],
      avatar: "https://images.unsplash.com/photo-1526673622543-855799988771?auto=format&fit=crop&q=80&w=200"
    },
    { 
      id: 'bream',
      name: "Leszcz", 
      method: "Grunt",
      color: '#8b5cf6', 
      baits: [
          { name: "Kukurydza", rank: 1, effectiveness: 88 },
          { name: "Biały robak", rank: 2, effectiveness: 70 },
          { name: "Kulki proteinowe", rank: 3, effectiveness: 30 }
      ],
      photos: [
          "https://images.unsplash.com/photo-1767021870685-69f7f83033d7?auto=format&fit=crop&q=80&w=400",
          "https://images.unsplash.com/photo-1620021376180-205161048450?auto=format&fit=crop&q=80&w=400"
      ],
      avatar: "https://images.unsplash.com/photo-1599488615731-7e5c2823528c?auto=format&fit=crop&q=80&w=200"
    },
     { 
      id: 'carp',
      name: "Karp", 
      method: "Grunt",
      color: '#f59e0b', 
      baits: [
          { name: "Kulki truskawka", rank: 1, effectiveness: 95 },
          { name: "Kukurydza", rank: 2, effectiveness: 80 },
          { name: "Pellet", rank: 3, effectiveness: 60 }
      ],
      photos: [
          "https://images.unsplash.com/photo-1544551763-77ef2d0cfc6c?auto=format&fit=crop&q=80&w=400"
      ],
      avatar: "https://images.unsplash.com/photo-1580216738917-7401d90470b1?auto=format&fit=crop&q=80&w=200"
    },
    { 
      id: 'catfish',
      name: "Sum", 
      method: "Spinning",
      color: '#3b82f6', 
      baits: [
          { name: "Wobler głęboki", rank: 1, effectiveness: 85 },
          { name: "Wątroba", rank: 2, effectiveness: 70 },
          { name: "Rosówka", rank: 3, effectiveness: 55 }
      ],
      photos: [
          "https://images.unsplash.com/photo-1548685123-6e695d314842?auto=format&fit=crop&q=80&w=400"
      ],
      avatar: "https://images.unsplash.com/photo-1627822016656-f036b4bd1a9f?auto=format&fit=crop&q=80&w=200"
    },
  ];

  return (
    <div className="mx-2 mb-20 p-5 rounded-[2.5rem] bg-[#0B1121] border border-white/5 shadow-2xl font-sans relative overflow-hidden">
       {/* Ambient Glow */}
       <div className="absolute top-0 right-0 w-64 h-64 bg-emerald-500/5 blur-[80px] rounded-full pointer-events-none" />

      {/* Header */}
      <div className="flex items-center justify-between mb-8 relative z-10">
        <h3 className="text-white font-bold text-lg flex items-center gap-2">
            <div className="p-1.5 rounded-lg bg-emerald-500/10 border border-emerald-500/20">
                <CircleDot size={16} className="text-emerald-400" />
            </div>
            Aktywność gatunków
        </h3>
        <span className="text-[10px] text-slate-500 font-bold uppercase tracking-wide bg-white/5 px-2 py-1 rounded-md border border-white/5">
            Ostatnie 7 dni
        </span>
      </div>
      
      {/* Horizontal Scroll List */}
      <div className="flex gap-4 overflow-x-auto pb-6 -mx-2 px-2 snap-x scrollbar-hide relative z-10">
        {fishes.map((fish) => (
          <div key={fish.id} className="min-w-[85vw] md:min-w-[320px] snap-center h-full">
             <FishCard 
                fish={fish} 
                onOpenGallery={() => setSelectedFish(fish)}
             />
          </div>
        ))}
        
        {/* Placeholder for "See More" */}
        <div className="min-w-[120px] snap-center flex items-center justify-center">
             <button className="flex flex-col items-center gap-3 group opacity-60 hover:opacity-100 transition-opacity">
                 <div className="w-16 h-16 rounded-full border-2 border-dashed border-white/20 flex items-center justify-center group-hover:border-white/40 transition-colors">
                     <TrendingUp size={24} className="text-slate-500 group-hover:text-white transition-colors" />
                 </div>
                 <span className="text-xs font-bold text-slate-500 text-center uppercase">Zobacz<br/>wszystkie</span>
             </button>
        </div>
      </div>

      <PhotoGalleryModal 
        fish={selectedFish} 
        isOpen={!!selectedFish} 
        onClose={() => setSelectedFish(null)} 
      />
    </div>
  );
};
