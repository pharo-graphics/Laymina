"
I check `LmClusterTreeLayout`: all leaves on the last level, leaves following one another with the gap, parents centered over their first and last child, and wide parents pushing their subtree without moving what follows twice.
"
Class {
	#name : 'LmClusterTreeLayoutTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'private' }
LmClusterTreeLayoutTest >> graphWithEdges: anArray [
	"anArray holds pairs of models; every model gets a 10 @ 10 node, in order of appearance. The layout is a cluster tree with gaps 5 and 20."

	| graph |
	graph := LmGraph new.
	graph layout: (LmClusterTreeLayout new
		 horizontalGap: 5;
		 verticalGap: 20;
		 yourself).
	anArray do: [ :pair | pair do: [ :each | (graph includesModel: each) ifFalse: [ graph addNode: each extent: 10 @ 10 ] ] ].
	anArray do: [ :pair | graph addEdgeFromModel: pair first toModel: pair last ].
	^ graph
]

{ #category : 'tests' }
LmClusterTreeLayoutTest >> testAllLeavesAreOnTheLastLevel [

	| result |
	result := (self graphWithEdges: #( #( #r #a ) #( #r #b ) #( #a #c ) #( #a #d ) )) computeLayout.
	self assert: (#( #b #c #d ) collect: [ :each | (result boundsOfModel: each) top ] as: Set) size equals: 1.
	self assert: (result boundsOfModel: #b) top equals: 60
]

{ #category : 'tests' }
LmClusterTreeLayoutTest >> testLeafAfterAShiftedSubtreeKeepsTheGap [

	| graph result |
	graph := self graphWithEdges: #( #( #r #a ) #( #r #b ) #( #r #e ) #( #a #c ) #( #b #d1 ) #( #b #d2 ) #( #b #d3 ) ).
	(graph nodeFor: #a) extent: 60 @ 10.
	(graph nodeFor: #b) extent: 60 @ 10.
	result := graph computeLayout.
	self assert: (result boundsOfModel: #e) left equals: (result boundsOfModel: #d3) right + 5
]

{ #category : 'tests' }
LmClusterTreeLayoutTest >> testLeavesFollowOneAnotherWithTheGap [

	| result |
	result := (self graphWithEdges: #( #( #r #a ) #( #r #b ) #( #a #c ) #( #a #d ) )) computeLayout.
	self assert: (#( #c #d #b ) collect: [ :each | (result boundsOfModel: each) left ]) equals: #( 0 15 30 )
]

{ #category : 'tests' }
LmClusterTreeLayoutTest >> testParentIsCenteredOverItsFirstAndLastChild [

	| result |
	result := (self graphWithEdges: #( #( #r #a ) #( #r #b ) #( #a #c ) #( #a #d ) )) computeLayout.
	self assert: (result boundsOfModel: #a) floatCenter x equals: 12.5.
	self assert: (result boundsOfModel: #r) floatCenter x equals: 23.75
]

{ #category : 'tests' }
LmClusterTreeLayoutTest >> testWideParentPushesItsSubtreeRight [

	| graph result |
	graph := self graphWithEdges: #( #( #r #a ) #( #r #b ) #( #a #c ) #( #b #d ) ).
	(graph nodeFor: #a) extent: 60 @ 10.
	(graph nodeFor: #b) extent: 60 @ 10.
	result := graph computeLayout.
	self assert: (result boundsOfModel: #b) left >= ((result boundsOfModel: #a) right + 5).
	self assert: (result boundsOfModel: #d) floatCenter x equals: (result boundsOfModel: #b) floatCenter x
]
