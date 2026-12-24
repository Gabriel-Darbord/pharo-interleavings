"
I am the machine of a run that is to be done again by real processes. I know which loop of a method a switch happened in.
"
Class {
	#name : 'ILRecordingMachine',
	#superclass : 'ILMachine',
	#instVars : [
		'jumpPC'
	],
	#category : 'Interleavings-Confirmation',
	#package : 'Interleavings',
	#tag : 'Confirmation'
}

{ #category : 'initialization' }
ILRecordingMachine >> initialize [
	super initialize.
	jumpPC := 0
]

{ #category : 'accessing' }
ILRecordingMachine >> loopNumber [
	"0 at the beginning of a method or of a block, else which of its loops goes back"

	jumpPC = 0 ifTrue: [ ^ 0 ].
	^ (1 to: jumpPC - 1) count: [ :index | (selectors at: index) == #loopTo: ]
]

{ #category : 'jumping' }
ILRecordingMachine >> loopTo: target [
	jumpPC := pc.
	super loopTo: target.
	jumpPC := 0
]
