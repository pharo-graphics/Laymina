"
I check `LmTreeLayout`: parents centered above children, contour packing, forests, cycles and shared children cut into a spanning forest, and the four orientations.
"
Class {
	#name : 'LmTreeLayoutTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'private' }
LmTreeLayoutTest >> graphWith: aLayout edges: anArray [
	"anArray holds pairs of models; every model gets a 10 @ 10 node, in order of appearance."

	| graph |
	graph := LmGraph new.
	graph layout: aLayout.
	anArray do: [ :pair | pair do: [ :each | (graph includesModel: each) ifFalse: [ graph addNode: each extent: 10 @ 10 ] ] ].
	anArray do: [ :pair | graph addEdgeFromModel: pair first toModel: pair last ].
	^ graph
]

{ #category : 'private' }
LmTreeLayoutTest >> layout [

	^ LmTreeLayout new
		  horizontalGap: 10;
		  verticalGap: 20;
		  yourself
]

{ #category : 'tests' }
LmTreeLayoutTest >> testBottomUpPutsTheRootsAtTheBottom [

	| result |
	result := (self
		           graphWith: (self layout
			            orientation: #bottomUp;
			            yourself)
		           edges: #( #( #r #a ) )) computeLayout.
	self assert: (result boundsOfModel: #r) top equals: 30.
	self assert: (result boundsOfModel: #a) top equals: 0
]

{ #category : 'tests' }
LmTreeLayoutTest >> testChildrenSortBlockOrdersSiblingsAndRoots [

	| result |
	result := (self
		           graphWith: (self layout
			            childrenSortBlock: [ :x :y | x <= y ];
			            yourself)
		           edges: #( #( #s #r ) #( #r #b ) #( #r #a ) #( #q #p ) )) computeLayout.
	self assert: (result boundsOfModel: #a) floatCenter x < (result boundsOfModel: #b) floatCenter x.
	self assert: (result boundsOfModel: #q) floatCenter x < (result boundsOfModel: #s) floatCenter x
]

{ #category : 'tests' }
LmTreeLayoutTest >> testCycleIsCutWhereTheWalkFirstMeetsIt [

	| result |
	result := (self graphWith: self layout edges: #( #( #a #b ) #( #b #c ) #( #c #a ) )) computeLayout.
	self assert: (#( #a #b #c ) collect: [ :each | (result boundsOfModel: each) top ]) equals: #( 0 30 60 )
]

{ #category : 'tests' }
LmTreeLayoutTest >> testDeepestParentsPutANodeUnderItsDeepestParent [

	| result |
	result := (self
		           graphWith: (self layout
			            parents: #deepest;
			            yourself)
		           edges: #( #( #r #c ) #( #r #a ) #( #a #c ) )) computeLayout.
	self assert: (result boundsOfModel: #c) floatCenter y > (result boundsOfModel: #a) floatCenter y
]

{ #category : 'tests' }
LmTreeLayoutTest >> testFirstParentsPutANodeUnderTheFirstParentReachingIt [

	| result |
	result := (self graphWith: self layout edges: #( #( #r #c ) #( #r #a ) #( #a #c ) )) computeLayout.
	self assert: (result boundsOfModel: #c) floatCenter y equals: (result boundsOfModel: #a) floatCenter y
]

{ #category : 'tests' }
LmTreeLayoutTest >> testLeftRightPutsTheRootsOnTheLeft [

	| result |
	result := (self
		           graphWith: (self layout
			            orientation: #leftRight;
			            yourself)
		           edges: #( #( #r #a ) #( #r #b ) )) computeLayout.
	self assert: (result boundsOfModel: #r) left equals: 0.
	self assert: (result boundsOfModel: #a) left equals: 30.
	self assert: (result boundsOfModel: #b) top equals: 20
]

{ #category : 'tests' }
LmTreeLayoutTest >> testNodeReachedTwiceKeepsItsFirstParent [

	| result |
	result := (self graphWith: self layout edges: #( #( #r #a ) #( #r #b ) #( #a #c ) #( #b #c ) )) computeLayout.
	self assert: (result boundsOfModel: #c) floatCenter x equals: (result boundsOfModel: #a) floatCenter x
]

{ #category : 'tests' }
LmTreeLayoutTest >> testParentIsCenteredAboveItsChildren [

	| result |
	result := (self graphWith: self layout edges: #( #( #r #a ) #( #r #b ) #( #r #c ) )) computeLayout.
	self assert: (result boundsOfModel: #r) floatCenter x equals: (result boundsOfModel: #b) floatCenter x.
	self assert: (result boundsOfModel: #a) top equals: 30
]

{ #category : 'tests' }
LmTreeLayoutTest >> testRightLeftPutsTheRootsOnTheRight [

	| result |
	result := (self
		           graphWith: (self layout
			            orientation: #rightLeft;
			            yourself)
		           edges: #( #( #r #a ) )) computeLayout.
	self assert: (result boundsOfModel: #r) left equals: 30.
	self assert: (result boundsOfModel: #a) left equals: 0
]

{ #category : 'tests' }
LmTreeLayoutTest >> testSeveralRootsMakeAForest [

	| result |
	result := (self graphWith: self layout edges: #( #( #r #a ) #( #s #b ) )) computeLayout.
	self assert: (result boundsOfModel: #r) top equals: 0.
	self assert: (result boundsOfModel: #s) top equals: 0.
	self assert: (result boundsOfModel: #s) left equals: 20
]

{ #category : 'tests' }
LmTreeLayoutTest >> testSubtreesArePackedByTheirContours [
	"The leaf b1 fits below the gap between the subtrees of a and b: b is only one gap away from a."

	| result |
	result := (self graphWith: self layout edges: #( #( #r #a ) #( #r #b ) #( #a #a1 ) #( #a #a2 ) #( #b #b1 ) )) computeLayout.
	self assert: (#( #r #a #b #a1 #a2 #b1 ) collect: [ :each | (result boundsOfModel: each) origin ]) equals: {
		(25 @ 0).
		(10 @ 30).
		(40 @ 30).
		(0 @ 60).
		(20 @ 60).
		(40 @ 60) }
]

{ #category : 'tests' }
LmTreeLayoutTest >> testWiderParentPushesSiblingSubtrees [

	| graph result |
	graph := LmGraph new.
	graph layout: self layout.
	graph addNode: #r extent: 10 @ 10.
	graph addNode: #wide extent: 50 @ 10.
	graph addNode: #next extent: 10 @ 10.
	graph addEdgeFromModel: #r toModel: #wide.
	graph addEdgeFromModel: #r toModel: #next.
	result := graph computeLayout.
	self assert: (result boundsOfModel: #next) left equals: (result boundsOfModel: #wide) right + 10
]
