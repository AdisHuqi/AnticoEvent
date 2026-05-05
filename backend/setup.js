#!/usr/bin/env node

const { exec } = require('child_process');
const path = require('path');

console.log('\n🚀 AnticoPlatform Backend Setup');
console.log('================================\n');

const commands = [
  {
    name: 'Setting up database tables...',
    cmd: 'node src/config/setupDatabase.js'
  },
  {
    name: 'Seeding database with test data...',
    cmd: 'node src/config/seedDatabase.js'
  }
];

let currentStep = 0;

function runCommand() {
  if (currentStep >= commands.length) {
    console.log('\n✅ Backend setup completed successfully!');
    console.log('\nNext steps:');
    console.log('  1. Start the backend: npm run dev');
    console.log('  2. Launch the Flutter app');
    console.log('\nThe app will now fetch all data from the backend.\n');
    process.exit(0);
  }

  const { name, cmd } = commands[currentStep];
  console.log(`\n${name}`);
  console.log('-'.repeat(40));

  exec(cmd, (error, stdout, stderr) => {
    if (error) {
      console.error(`\n❌ Error: ${error.message}`);
      if (stderr) console.error(stderr);
      process.exit(1);
    }

    console.log(stdout);
    if (stderr && !stderr.includes('info')) console.log(stderr);

    currentStep++;
    runCommand();
  });
}

runCommand();
