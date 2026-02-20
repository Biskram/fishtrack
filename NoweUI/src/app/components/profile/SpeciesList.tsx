import React, { useState } from 'react';
import { ChevronDown, ChevronUp, Image as ImageIcon } from 'lucide-react';

interface Species {
  name: string;
  count: number;
  photos: string[];
}

export const SpeciesList = () => {
  const [expandedSpecies, setExpandedSpecies] = useState<string | null>(null);

  const speciesList: Species[] = [
    {
      name: 'Szczupak',
      count: 34,
      photos: [
        'https://images.unsplash.com/photo-1580216738917-7401d90470b1?auto=format&fit=crop&q=80&w=300',
        'https://images.unsplash.com/photo-1548685123-6e695d314842?auto=format&fit=crop&q=80&w=300',
        'https://images.unsplash.com/photo-1599488615731-7e5c2823528c?auto=format&fit=crop&q=80&w=300'
      ]
    },
    {
      name: 'Okoń',
      count: 15,
      photos: [
        'https://images.unsplash.com/photo-1548685123-6e695d314842?auto=format&fit=crop&q=80&w=300',
        'https://images.unsplash.com/photo-1522069169874-c58ec4b76be5?auto=format&fit=crop&q=80&w=300'
      ]
    },
    {
      name: 'Leszcz',
      count: 8,
      photos: [
        'https://images.unsplash.com/photo-1599488615731-7e5c2823528c?auto=format&fit=crop&q=80&w=300'
      ]
    },
    {
        name: 'Sandacz',
        count: 3,
        photos: [
          'https://images.unsplash.com/photo-1522069169874-c58ec4b76be5?auto=format&fit=crop&q=80&w=300'
        ]
      }
  ];

  const toggleSpecies = (name: string) => {
    if (expandedSpecies === name) {
      setExpandedSpecies(null);
    } else {
      setExpandedSpecies(name);
    }
  };

  return (
    <div className="px-4 pb-20">
      <h3 className="text-lg font-bold text-white mb-4 px-2">Złowione gatunki</h3>
      <div className="flex flex-col gap-3">
        {speciesList.map((species) => (
          <div 
            key={species.name}
            className={`bg-[#1F2B48] rounded-[1.5rem] border border-white/5 overflow-hidden transition-all duration-300 ${expandedSpecies === species.name ? 'ring-2 ring-[#426BC2]/50' : ''}`}
          >
            <div 
                onClick={() => toggleSpecies(species.name)}
                className="p-4 flex items-center justify-between cursor-pointer active:bg-white/5 transition-colors"
            >
                <div className="flex items-center gap-3">
                    <div className="w-10 h-10 rounded-full bg-[#2A3C5E] flex items-center justify-center border border-white/5">
                        <span className="text-lg">🐟</span>
                    </div>
                    <div>
                        <h4 className="text-base font-bold text-white leading-tight">{species.name}</h4>
                        <p className="text-xs text-slate-400 font-medium">{species.count} sztuk</p>
                    </div>
                </div>
                <div className={`w-8 h-8 rounded-full flex items-center justify-center transition-all ${expandedSpecies === species.name ? 'bg-[#426BC2] text-white rotate-180' : 'bg-white/5 text-slate-400'}`}>
                    <ChevronDown size={18} />
                </div>
            </div>

            {/* Expanded Content: Photos */}
            {expandedSpecies === species.name && (
                <div className="px-4 pb-4 animate-in slide-in-from-top-2 duration-200">
                    <div className="h-px w-full bg-white/5 mb-4" />
                    <div className="flex gap-3 overflow-x-auto pb-2 -mx-4 px-4 scrollbar-hide">
                        {species.photos.map((photo, index) => (
                            <div key={index} className="shrink-0 w-24 h-24 rounded-xl overflow-hidden border border-white/10 relative group">
                                <img src={photo} alt={`${species.name} ${index}`} className="w-full h-full object-cover" />
                                <div className="absolute inset-0 bg-black/0 group-hover:bg-black/10 transition-colors" />
                            </div>
                        ))}
                         <div className="shrink-0 w-24 h-24 rounded-xl border border-dashed border-white/10 bg-white/5 flex flex-col items-center justify-center text-slate-400 gap-1">
                             <ImageIcon size={16} />
                             <span className="text-[10px] font-bold">Galeria</span>
                        </div>
                    </div>
                </div>
            )}
          </div>
        ))}
      </div>
    </div>
  );
};
