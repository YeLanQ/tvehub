import { createApp } from 'vue'
import App from './App.vue'

/* L0 令牌 → L1 主题 → L0 基础样式（顺序即层叠顺序） */
import './design/tokens.css'
import './design/theme.css'
import './design/base.css'

import { site } from './content/site'

document.title = site.title

createApp(App).mount('#app')