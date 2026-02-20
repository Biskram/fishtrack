import React, { useState } from 'react';
import { SpotPage } from './pages/SpotPage';
import { HomePage } from './pages/HomePage';
import { HistoryPage } from './pages/HistoryPage';
import { ProfilePage } from './pages/ProfilePage';
import { FeedPage } from './pages/FeedPage';

export default function App() {
  // Simple state-based routing
  const [currentPage, setCurrentPage] = useState('home');

  return (
    <>
      {currentPage === 'home' && <HomePage onNavigate={setCurrentPage} />}
      
      {currentPage === 'spot' && (
          <div className="relative">
              <button 
                onClick={() => setCurrentPage('home')}
                className="fixed top-6 left-4 z-50 w-10 h-10 bg-black/20 backdrop-blur-md rounded-full flex items-center justify-center text-white border border-white/10"
              >
                  ←
              </button>
              <SpotPage />
          </div>
      )}

      {currentPage === 'history' && <HistoryPage onNavigate={setCurrentPage} />}
      
      {currentPage === 'feed' && <FeedPage onNavigate={setCurrentPage} />}

      {currentPage === 'profile' && <ProfilePage onNavigate={setCurrentPage} />} 
    </>
  );
}
