    const launch = document.getElementById('club-launch');
    window.addEventListener('flutter-first-frame', () => {
      requestAnimationFrame(() => launch.remove());
    }, { once: true });
    window.addEventListener('error', (event) => {
      if (event.target?.id === 'club-bootstrap') {
        launch.querySelector('span').textContent =
          'Апп ачаалагдсангүй. Хуудсаа дахин ачаална уу.';
      }
    }, true);
