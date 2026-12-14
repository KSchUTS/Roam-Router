// ESLint for the LuCI front end (src/**/*.js). Run: npm --prefix ci run lint
//
// LuCI loads views and classes ('require ...' modules) as function bodies: the file
// ends with a top-level `return view.extend({...})`, and L, E, _ and N_ are provided
// by luci.js. So these files are "scripts with a global return", not ES modules.
import js from '@eslint/js';
import globals from 'globals';

const luciGlobals = {
	L: 'readonly',   // luci.js runtime
	E: 'readonly',   // DOM element builder
	_: 'readonly',   // translation
	N_: 'readonly',  // plural translation
};

/* LuCI's 'require <module> [as <name>]' lines pass each module to the file as a
   variable. This processor declares them for ESLint with a global comment added
   after the last line, so line numbers of everything else stay the same. */
const REQUIRE = /^\s*'require\s+([A-Za-z0-9_.]+)(?:\s+as\s+([A-Za-z_$][\w$]*))?'\s*;?\s*$/;
const requires = new Map();   // file name -> { variable: line of its 'require' }
const luci = {
	processors: {
		view: {
			preprocess(text, filename) {
				const lines = text.split('\n'), names = {};
				lines.forEach((line, i) => {
					const m = REQUIRE.exec(line);
					if (m && /^[A-Za-z_$][\w$]*$/.test(m[2] || m[1])) names[m[2] || m[1]] = i + 1;
				});
				requires.set(filename, { names, count: lines.length });
				const list = Object.keys(names);
				return [ list.length ? text + '\n/* global ' + list.join(', ') + ' */\n' : text ];
			},
			postprocess(messages, filename) {
				const info = requires.get(filename);
				requires.delete(filename);
				/* An unused require is reported on the added comment: point at the require line. */
				return messages.flat().map((m) => {
					if (!info || m.line <= info.count) return m;
					const name = (/^'([^']+)'/.exec(m.message) || [])[1];
					const line = info.names[name] || info.count;
					return { ...m, line, column: 1, endLine: undefined, endColumn: undefined,
						message: m.message.replace('is defined but never used', "is required but never used") };
				});
			},
			supportsAutofix: false,
		},
	},
};

export default [
	{
		ignores: [ 'ci/**', 'output/**', 'build/**' ],
	},
	{
		files: [ 'src/**/*.js' ],
		...js.configs.recommended,
	},
	{
		files: [ 'src/**/*.js' ],
		plugins: { luci },
		processor: 'luci/view',
		languageOptions: {
			// Kept at ES2020 so the pages still run on older phone and tablet browsers.
			ecmaVersion: 2020,
			sourceType: 'script',
			parserOptions: { ecmaFeatures: { globalReturn: true } },
			globals: { ...globals.browser, ...luciGlobals },
		},
		linterOptions: { reportUnusedDisableDirectives: 'error' },
		rules: {
			// Empty catch is used on purpose (e.g. localStorage that may be blocked).
			'no-empty': [ 'error', { allowEmptyCatch: true } ],
			'no-unused-vars': [ 'error', { args: 'none', caughtErrors: 'none' } ],
			'no-undef': 'error',
			'no-implicit-globals': 'error',
			'no-redeclare': 'error',
			'no-dupe-keys': 'error',
			'no-unreachable': 'error',
		},
	},
];
