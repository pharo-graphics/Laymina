Class {
	#name : 'LmCircularCrossingReducerTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'private' }
LmCircularCrossingReducerTest >> levelOf: aSequence edges: anArray [
	"Answer the level of 10 @ 10 nodes for the models of aSequence, in that order, with an edge for each pair of anArray."

	| graph |
	graph := LmGraph new.
	graph nodes: aSequence extent: [ :each | 10 @ 10 ].
	anArray do: [ :each | graph addEdgeFromModel: each first toModel: each last ].
	^ LmLevel childrenOf: graph
]

{ #category : 'private' }
LmCircularCrossingReducerTest >> shuffledRing [
	"Answer a ring of twelve numbers whose nodes come in a scrambled order."

	^ self levelOf: #( 1 7 3 9 5 11 2 8 4 10 6 12 ) edges: ((1 to: 12) collect: [ :each |
		   {
			   each.
			   (each \\ 12 + 1) } ])
]

{ #category : 'tests' }
LmCircularCrossingReducerTest >> testChordsSharingAnEndDoNotCross [

	| level |
	level := self levelOf: #( #a #b #c #d ) edges: #( #( #a #c ) #( #c #b ) #( #d #c ) ).
	self assert: (LmCircularCrossingReducer on: level) crossings equals: 0
]

{ #category : 'tests' }
LmCircularCrossingReducerTest >> testCompleteGraphKeepsItsUnavoidableCrossings [

	| edges reducer |
	edges := OrderedCollection new.
	1 to: 5 do: [ :i |
		i + 1 to: 5 do: [ :j |
			edges add: {
				i.
				j } ] ].
	reducer := LmCircularCrossingReducer on: (self levelOf: (1 to: 5) edges: edges asArray).
	reducer reduce.
	self assert: reducer crossings equals: 5
]

{ #category : 'tests' }
LmCircularCrossingReducerTest >> testCrossingsCountChordsWhoseEndsInterleave [

	| level |
	level := self levelOf: #( #a #b #c #d ) edges: #( #( #a #c ) #( #b #d ) #( #a #b ) ).
	self assert: (LmCircularCrossingReducer on: level) crossings equals: 1
]

{ #category : 'tests' }
LmCircularCrossingReducerTest >> testGoodGivenOrderIsNeverMadeWorse [

	| reducer before |
	reducer := LmCircularCrossingReducer on: (LmLevel childrenOf: LmLayout ringSample graph).
	before := reducer crossings.
	reducer reduce.
	self assert: reducer crossings <= before
]

{ #category : 'tests' }
LmCircularCrossingReducerTest >> testOuterplanarGraphGetsNoCrossing [

	| edges reducer |
	edges := ((1 to: 8) collect: [ :each |
		          {
			          each.
			          (each \\ 8 + 1) } ]) , #( #( 1 3 ) #( 3 5 ) #( 5 7 ) #( 1 5 ) ).
	reducer := LmCircularCrossingReducer on: (self levelOf: #( 5 2 8 3 6 1 4 7 ) edges: edges).
	reducer reduce.
	self assert: reducer crossings equals: 0
]

{ #category : 'tests' }
LmCircularCrossingReducerTest >> testReducedOrderHoldsEveryNodeOnce [

	| level reducer |
	level := self shuffledRing.
	reducer := LmCircularCrossingReducer on: level.
	reducer reduce.
	self assert: reducer order size equals: 12.
	self assert: reducer order asIdentitySet equals: level nodes asIdentitySet
]

{ #category : 'tests' }
LmCircularCrossingReducerTest >> testScrambledRingGetsNoCrossing [

	| reducer |
	reducer := LmCircularCrossingReducer on: self shuffledRing.
	self assert: reducer crossings > 0.
	reducer reduce.
	self assert: reducer crossings equals: 0
]
