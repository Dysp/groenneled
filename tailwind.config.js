/** @type {import('tailwindcss').Config} */
module.exports = {
  content: [
    './views/**/*.{erb,html}',
    './assets/**/*.js',
    './*.rb'
  ],
  theme: {
    extend: {
      colors: {
        forest: '#20382e',
        ink: '#242c27',
        cream: '#fafbf9',
        mist: '#e8efec',
        rule: '#cdd8d2',
        lime: '#e8e7e1',
        muted: '#4f5d55'
      },
      fontFamily: {
        sans: ['"DM Sans"', 'sans-serif'],
        display: ['Newsreader', 'Georgia', 'serif']
      }
    }
  },
  plugins: []
}
