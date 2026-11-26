"
I check `LmNonLayeredTreeLayout`: each child starts the level gap after its own parent, subtrees are packed by bands of depth, and no two nodes overlap.
"
Class {
	#name : 'LmNonLayeredTreeLayoutTest',
	#superclass : 'TestCase',
	#instVars : [
		'result'
	],
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'running' }
LmNonLayeredTreeLayoutTest >> boundsOf: aModel [

	^ result boundsOfModel: aModel
]

{ #category : 'running' }
LmNonLayeredTreeLayoutTest >> lay: anArray extents: anExtentArray with: aLayout [
	"Lay out with aLayout the pairs of models of anArray; anExtentArray holds associations from a model to its extent, every other model gets a 10 @ 10 node."

	| graph extents |
	extents := Dictionary newFrom: anExtentArray.
	graph := LmGraph new.
	graph layout: aLayout.
	anArray do: [ :pair |
		pair do: [ :each |
			(graph includesModel: each) ifFalse: [ graph addNode: each extent: (extents at: each ifAbsent: [ 10 @ 10 ]) ] ] ].
	anArray do: [ :pair | graph addEdgeFromModel: pair first toModel: pair last ].
	result := graph computeLayout
]

{ #category : 'running' }
LmNonLayeredTreeLayoutTest >> layout [

	^ LmNonLayeredTreeLayout new
		  horizontalGap: 5;
		  verticalGap: 20;
		  yourself
]

{ #category : 'tests' }
LmNonLayeredTreeLayoutTest >> testChildOfAShortParentIsHigherThanChildOfATallOne [

	self lay: #( #( #r #a ) #( #r #b ) #( #a #c ) #( #b #d ) ) extents: { (#a -> (10 @ 50)) } with: self layout.
	self assert: (self boundsOf: #d) top < (self boundsOf: #c) top
]

{ #category : 'tests' }
LmNonLayeredTreeLayoutTest >> testChildStartsAVerticalGapBelowItsParent [

	self lay: #( #( #r #a ) #( #a #c ) ) extents: { (#a -> (10 @ 50)) } with: self layout.
	self assert: (self boundsOf: #c) top equals: (self boundsOf: #a) bottom + 20
]

{ #category : 'tests' }
LmNonLayeredTreeLayoutTest >> testDeepNodeIsPushedAwayFromATallNeighbor [

	self
		lay: #( #( #r #a ) #( #r #b ) #( #b #d ) )
		extents: {
			(#a -> (10 @ 100)).
			(#d -> (60 @ 10)) }
		with: self layout.
	self assert: (self boundsOf: #d) left >= ((self boundsOf: #a) right + 5)
]

{ #category : 'tests' }
LmNonLayeredTreeLayoutTest >> testLeftRightPutsAChildAVerticalGapRightOfItsParent [

	self lay: #( #( #r #a ) ) extents: { (#r -> (30 @ 10)) } with: (self layout
		 orientation: #leftRight;
		 yourself).
	self assert: (self boundsOf: #a) left equals: (self boundsOf: #r) right + 20
]

{ #category : 'tests' }
LmNonLayeredTreeLayoutTest >> testNoTwoNodesOverlapInAClassHierarchy [

	| graph bounds |
	graph := LmGraph new.
	graph layout: self layout.
	graph
		nodes: (Collection withAllSubclasses asSortedCollection: [ :a :b | a name <= b name ])
		extent: [ :each | 20 @ (each numberOfMethods max: 5) ].
	graph edgesFrom: #superclass.
	result := graph computeLayout.
	bounds := graph nodes collect: [ :each | result boundsOf: each ].
	self assert:
		((1 to: bounds size) allSatisfy: [ :i | (i + 1 to: bounds size) noneSatisfy: [ :j | (bounds at: i) intersects: (bounds at: j) ] ])
]

{ #category : 'tests' }
LmNonLayeredTreeLayoutTest >> testParentIsCenteredAboveItsChildren [

	self
		lay: #( #( #r #a ) #( #r #b ) )
		extents: {
			(#a -> (10 @ 50)).
			(#b -> (30 @ 10)) }
		with: self layout.
	self assert: (self boundsOf: #r) floatCenter x equals: (self boundsOf: #a) floatCenter x + (self boundsOf: #b) floatCenter x / 2
]

{ #category : 'tests' }
LmNonLayeredTreeLayoutTest >> testThirdSiblingKeepsAwayFromADeepFirstSibling [

	self
		lay: #( #( #r #a ) #( #r #b ) #( #r #c ) #( #a #a1 ) #( #c #c1 ) )
		extents: {
			(#a1 -> (60 @ 10)).
			(#c1 -> (60 @ 10)) }
		with: self layout.
	self assert: (self boundsOf: #c1) left >= ((self boundsOf: #a1) right + 5)
]
