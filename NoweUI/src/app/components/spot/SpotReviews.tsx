import React, { useState } from 'react';
import { Star, MessageSquare, ThumbsUp, ThumbsDown, X, User } from 'lucide-react';
import Slider from 'react-slick';
import "slick-carousel/slick/slick.css";
import "slick-carousel/slick/slick-theme.css";

const ReviewCard = ({ name, date, rating, text, helpful, unhelpful }: any) => {
    return (
        <div className="bg-[#1F2B48]/60 p-5 rounded-3xl border border-white/5 h-full relative group flex flex-col justify-between min-h-[180px]">
            <div>
                <div className="flex justify-between items-start mb-3">
                    <div className="flex items-center gap-3">
                        <div className="w-10 h-10 rounded-full bg-gradient-to-br from-blue-500 to-blue-700 flex items-center justify-center text-white font-bold shadow-lg">
                            {name.charAt(0)}
                        </div>
                        <div>
                            <h4 className="text-white font-bold text-sm">{name}</h4>
                            <span className="text-xs text-slate-500">{date}</span>
                        </div>
                    </div>
                    <div className="flex gap-0.5">
                        {[1, 2, 3, 4, 5].map((star) => (
                            <Star 
                                key={star} 
                                size={12} 
                                className={`${star <= rating ? 'text-amber-400 fill-amber-400' : 'text-slate-700 fill-slate-700'}`} 
                            />
                        ))}
                    </div>
                </div>
                <p className="text-slate-300 text-sm leading-relaxed mb-4">
                    {text}
                </p>
            </div>
            <div className="flex items-center gap-4 mt-auto">
                <button className="flex items-center gap-1.5 text-xs text-slate-500 hover:text-emerald-400 transition-colors group/btn">
                    <ThumbsUp size={14} className="group-hover/btn:scale-110 transition-transform" />
                    <span className="font-medium">Pomocna ({helpful})</span>
                </button>
                <button className="flex items-center gap-1.5 text-xs text-slate-500 hover:text-red-400 transition-colors group/btn">
                    <ThumbsDown size={14} className="group-hover/btn:scale-110 transition-transform" />
                    <span className="font-medium">Niepomocna ({unhelpful})</span>
                </button>
            </div>
        </div>
    );
};

const RatingRow = ({ label, value, onChange }: { label: string, value: number, onChange: (val: number) => void }) => {
    return (
        <div className="flex justify-between items-center py-1">
            <span className="text-slate-400 text-sm font-medium">{label}</span>
            <div className="flex gap-1">
                {[1, 2, 3, 4, 5].map((star) => (
                    <button 
                        key={star} 
                        onClick={() => onChange(star)}
                        className="focus:outline-none transition-transform active:scale-90"
                    >
                        <Star 
                            size={16} 
                            className={`${star <= value ? 'text-amber-400 fill-amber-400' : 'text-slate-700'}`} 
                        />
                    </button>
                ))}
            </div>
        </div>
    );
};

export const SpotReviews = () => {
  const [showAddReview, setShowAddReview] = useState(false);
  const [ratings, setRatings] = useState({
      cleanliness: 0,
      biteCount: 0,
      fishCondition: 0,
      access: 0,
      quiet: 0,
      fishingSpots: 0
  });

  const reviews = [
      {
          id: 1,
          name: "Marek W.",
          date: "2 dni temu",
          rating: 5,
          text: "Świetna miejscówka! Ryby biorą jak szalone, szczególnie rano. Czysto i spokojnie, polecam każdemu kto szuka relaksu.",
          helpful: 12,
          unhelpful: 1
      },
      {
          id: 2,
          name: "Krzysztof N.",
          date: "Tydzień temu",
          rating: 4,
          text: "Dojazd trochę trudny po deszczu, ale warto. Szczupaki ładne, chociaż trzeba się namachać.",
          helpful: 8,
          unhelpful: 0
      },
      {
          id: 3,
          name: "Anna K.",
          date: "Miesiąc temu",
          rating: 5,
          text: "Moje ulubione miejsce na weekend. Cisza, spokój i piękne widoki. Rybostan też dopisuje.",
          helpful: 24,
          unhelpful: 2
      }
  ];

  const sliderSettings = {
      dots: true,
      infinite: false,
      speed: 500,
      slidesToShow: 1.1,
      slidesToScroll: 1,
      arrows: false,
      className: "review-slider"
  };

  const stats = [
      { label: "Dojazd", val: 90 },
      { label: "Czystość", val: 65 },
      { label: "Presja", val: 30 },
      { label: "Ilość brań", val: 85 },
      { label: "Kondycja ryb", val: 95 },
      { label: "Spokój", val: 75 },
  ];

  return (
    <div className="mx-2 mt-4 p-5 rounded-[2.5rem] bg-[#0B1121] border border-white/5 shadow-2xl relative overflow-hidden font-sans">
       {/* Ambient Glow */}
       <div className="absolute bottom-0 right-0 w-64 h-64 bg-amber-500/5 blur-[80px] rounded-full pointer-events-none" />

       <div className="flex items-center justify-between mb-6 relative z-10">
            <div className="flex items-center gap-2">
                <div className="p-1.5 rounded-lg bg-amber-500/10 border border-amber-500/20">
                    <Star size={16} className="text-amber-400 fill-amber-400" />
                </div>
                <h3 className="text-white font-bold text-lg">Opinie miejscówki</h3>
            </div>
            
            <button 
                onClick={() => setShowAddReview(!showAddReview)}
                className="px-4 py-2 bg-blue-600 hover:bg-blue-500 text-white text-xs font-bold rounded-xl transition-all shadow-lg shadow-blue-600/20"
            >
                {showAddReview ? 'Anuluj' : 'Dodaj opinię'}
            </button>
       </div>

        {/* Add Review Form - Collapsible */}
        <div className={`overflow-hidden transition-all duration-500 ease-in-out ${showAddReview ? 'max-h-[800px] opacity-100 mb-8' : 'max-h-0 opacity-0'}`}>
            <div className="bg-[#1F2B48] rounded-3xl p-5 border border-white/10 relative">
                <div className="flex justify-between items-center mb-4">
                    <h4 className="text-white font-bold text-sm">Dodaj swoją opinię</h4>
                    <button onClick={() => setShowAddReview(false)} className="text-slate-500 hover:text-white"><X size={16} /></button>
                </div>
                
                <div className="flex flex-col gap-1 mb-4">
                    <RatingRow label="Czystość" value={ratings.cleanliness} onChange={(v) => setRatings({...ratings, cleanliness: v})} />
                    <RatingRow label="Ilość brań" value={ratings.biteCount} onChange={(v) => setRatings({...ratings, biteCount: v})} />
                    <RatingRow label="Kondycja ryb" value={ratings.fishCondition} onChange={(v) => setRatings({...ratings, fishCondition: v})} />
                    <RatingRow label="Dojazd" value={ratings.access} onChange={(v) => setRatings({...ratings, access: v})} />
                    <RatingRow label="Spokój" value={ratings.quiet} onChange={(v) => setRatings({...ratings, quiet: v})} />
                    <RatingRow label="Miejsca do łowienia" value={ratings.fishingSpots} onChange={(v) => setRatings({...ratings, fishingSpots: v})} />
                </div>

                <textarea 
                    placeholder="Napisz co myślisz o tym miejscu..." 
                    className="w-full bg-[#0B1121] border border-white/5 rounded-xl p-3 text-sm text-white placeholder-slate-600 focus:outline-none focus:border-blue-500/50 min-h-[100px] mb-4 resize-none"
                />

                <button className="w-full py-3 bg-blue-600 hover:bg-blue-500 text-white font-bold rounded-xl transition-colors shadow-lg">
                    Opublikuj opinię
                </button>
            </div>
        </div>
      
       {/* Summary Stats */}
       <div className="bg-[#1F2B48]/40 rounded-3xl p-5 border border-white/5 relative overflow-hidden z-10 mb-6">
         <div className="flex flex-col md:flex-row gap-6">
            <div className="flex flex-row md:flex-col items-center justify-between md:justify-center p-4 bg-[#0B1121] rounded-2xl border border-amber-500/20 shadow-lg md:min-w-[120px]">
               <div className="flex flex-col items-center">
                   <span className="text-4xl font-bold text-white tracking-tight">4.8</span>
                   <div className="flex gap-0.5 mt-1">
                      {[1,2,3,4,5].map(i => (
                        <Star key={i} size={10} className="text-amber-400 fill-amber-400" />
                      ))}
                   </div>
               </div>
               <span className="text-[9px] font-bold text-slate-500 uppercase tracking-wide mt-2">128 opinii</span>
            </div>

            <div className="flex-1 grid grid-cols-2 gap-x-6 gap-y-3">
               {stats.map((stat, i) => (
                 <div key={i} className="flex flex-col gap-1">
                    <div className="flex justify-between items-end">
                       <span className="text-[9px] font-bold text-slate-400 uppercase tracking-wide truncate">{stat.label}</span>
                       <span className="text-[9px] font-bold text-white">{stat.val/20}/5</span>
                    </div>
                    <div className="h-1.5 w-full bg-black/20 rounded-full overflow-hidden">
                        <div 
                            className="h-full bg-amber-400 rounded-full" 
                            style={{ width: `${stat.val}%`, opacity: 0.8 + (stat.val/500) }} 
                        />
                    </div>
                 </div>
               ))}
            </div>
         </div>
       </div>

        {/* User Reviews Carousel */}
        <div className="mb-4 -mx-2 px-2">
            <Slider {...sliderSettings}>
                {reviews.map(review => (
                    <div key={review.id} className="px-2 h-full py-2">
                        <ReviewCard {...review} />
                    </div>
                ))}
            </Slider>
        </div>

       <button className="w-full mt-2 py-3 bg-white/5 hover:bg-white/10 border border-white/5 rounded-2xl text-slate-300 font-bold text-sm flex items-center justify-center gap-2 transition-colors">
            <MessageSquare size={16} className="text-slate-400" />
            Zobacz wszystkie opinie
       </button>
    </div>
  );
};
