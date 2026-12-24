"
I make the switches of a schedule that was found with other code, where the steps of the processes have other numbers. I make each switch the first time its process is in the method where the switch was.
"
Class {
	#name : 'ILPlaceReplay',
	#superclass : 'ILLooseReplay',
	#category : 'Interleavings-Search',
	#package : 'Interleavings',
	#tag : 'Search'
}

{ #category : 'deciding' }
ILPlaceReplay >> isDue: aSwitch in: aScheduler [
	^ aSwitch isAt: aScheduler code
]
