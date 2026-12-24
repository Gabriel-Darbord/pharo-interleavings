"
I stand in for the `Transcript` while a test runs under the library. I drop what is written: the same lines would come thousands of times, and the real one belongs to the other processes of the image.
"
Class {
	#name : 'ILTranscript',
	#superclass : 'Stream',
	#category : 'Interleavings-Machine',
	#package : 'Interleavings',
	#tag : 'Machine'
}

{ #category : 'dropping' }
ILTranscript >> << anObject [
	^ self
]

{ #category : 'dropping' }
ILTranscript >> clear [
]

{ #category : 'dropping' }
ILTranscript >> cr [
]

{ #category : 'dropping' }
ILTranscript >> crShow: anObject [
]

{ #category : 'dropping' }
ILTranscript >> critical: aBlock [
	^ aBlock value
]

{ #category : 'dropping' }
ILTranscript >> endEntry [
]

{ #category : 'dropping' }
ILTranscript >> flush [
]

{ #category : 'dropping' }
ILTranscript >> newLine [
]

{ #category : 'dropping' }
ILTranscript >> nextPut: anObject [
	^ anObject
]

{ #category : 'dropping' }
ILTranscript >> nextPutAll: aCollection [
	^ aCollection
]

{ #category : 'dropping' }
ILTranscript >> print: anObject [
]

{ #category : 'dropping' }
ILTranscript >> show: anObject [
]

{ #category : 'dropping' }
ILTranscript >> showCr: anObject [
]

{ #category : 'dropping' }
ILTranscript >> space [
]

{ #category : 'dropping' }
ILTranscript >> tab [
]

{ #category : 'dropping' }
ILTranscript >> trace: anObject [
]

{ #category : 'dropping' }
ILTranscript >> traceCr: anObject [
]
