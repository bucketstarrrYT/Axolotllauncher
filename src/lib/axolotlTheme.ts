// Small runtime stylesheet keeps the Axolotl palette out of the launch CSS budget.
const css = `
:root{--m-bg:#15101f!important;--m-surface:#21182f!important;--m-surface-2:#2b1e3c!important;--m-raised:#352448!important;--m-inset:#100b18!important;--m-border:rgba(224,174,255,.12)!important;--m-border-strong:rgba(236,190,255,.24)!important;--m-fg:#fff4ff!important;--m-fg-muted:rgba(255,244,255,.82)!important;--m-fg-subtle:rgba(255,230,255,.68)!important;--m-fg-faint:rgba(255,224,255,.48)!important;--m-accent:#e7a0e9!important;--m-accent-hover:#f2b9f0!important;--m-accent-fg:#24152d!important;--m-accent-rgb:231,160,233!important;--m-grad:linear-gradient(120deg,#e99ddc 0%,#a58aff 54%,#8b7bff 100%)!important;--m-success:#b59cff!important;--m-success-soft:rgba(181,156,255,.14)!important;--m-info:#9cbbff!important;--m-ruby:#e99ddc!important;--m-ruby-hi:#ffc2ec!important;--m-ruby-lo:#a75dba!important;color-scheme:dark}
html,body{background:#15101f!important}
body{background:radial-gradient(ellipse at 12% 4%,rgba(220,133,225,.14),transparent 36%),radial-gradient(ellipse at 88% 82%,rgba(135,117,255,.15),transparent 40%),linear-gradient(145deg,#15101f,#1b1328 58%,#171226)!important}
body::before{content:"";position:fixed;inset:-24%;z-index:0;pointer-events:none;opacity:.44;background:radial-gradient(circle at 26% 32%,rgba(240,161,229,.13),transparent 22%),radial-gradient(circle at 72% 66%,rgba(151,126,255,.13),transparent 25%);animation:axolotl-drift 24s ease-in-out infinite alternate}
#root{position:relative;z-index:1;min-height:100vh}
.titlebar{background:rgba(25,17,37,.92)!important;border-bottom-color:rgba(233,157,220,.15)!important}
.tb-name{color:#f2b6eb!important;letter-spacing:.12em}
.btn.primary,.btn.primary:hover{background:var(--m-grad)!important;color:#24152d!important}
.lb-btn,.tb-back,.tb-btn{transition:transform .18s ease,border-color .18s ease,background-color .18s ease}
.lb-btn:hover,.tb-back:hover,.tb-btn:hover{border-color:rgba(233,157,220,.46)!important}
@keyframes axolotl-drift{from{transform:translate3d(-1.5%,-1%,0) rotate(-2deg) scale(1)}to{transform:translate3d(1.5%,1%,0) rotate(2deg) scale(1.04)}}
@media(prefers-reduced-motion:reduce){body::before{animation:none!important}*,*::before,*::after{scroll-behavior:auto!important}}
`;
const style = document.createElement('style');
style.dataset.axolotlTheme = 'true';
style.textContent = css;
document.head.appendChild(style);
