"
I say how to load Interleavings.

The default group loads the library alone, without its tests:

```smalltalk
Metacello new
	baseline: 'Interleavings';
	repository: 'github://Gabriel-Darbord/pharo-interleavings:main/src';
	load.
```

- `Core`: the library.
- `Tests`: the library and its tests.
- `Benchmarks`: known concurrency bugs written again in Pharo, and what measures the library with them.
- `RealBugs`: tests of other libraries, where the library finds bugs that were corrected since. The other libraries are loaded separately.
"
Class {
	#name : 'BaselineOfInterleavings',
	#superclass : 'BaselineOf',
	#category : 'BaselineOfInterleavings',
	#package : 'BaselineOfInterleavings'
}

{ #category : 'baselines' }
BaselineOfInterleavings >> baseline: spec [

	<baseline>
	spec for: #common do: [
			spec
				package: 'Interleavings';
				package: 'Interleavings-Tests' with: [ spec requires: #( 'Interleavings' ) ];
				package: 'Interleavings-Benchmarks' with: [ spec requires: #( 'Interleavings' ) ];
				package: 'Interleavings-RealBugs' with: [ spec requires: #( 'Interleavings' ) ].
			spec
				group: 'default' with: #( 'Core' );
				group: 'Core' with: #( 'Interleavings' );
				group: 'Tests' with: #( 'Core' 'Interleavings-Tests' 'Interleavings-Benchmarks' );
				group: 'Benchmarks' with: #( 'Core' 'Interleavings-Benchmarks' );
				group: 'RealBugs' with: #( 'Core' 'Interleavings-RealBugs' ) ]
]
