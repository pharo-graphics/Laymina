"
I check that `LmIndentedTreeLayout` puts one node per row in depth-first order, each child one indent away from its parent, on the side its direction gives.
"
Class {
	#name : 'LmIndentedTreeLayoutTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'private' }
LmIndentedTreeLayoutTest >> resultWith: aLayout [
	"r has children a (holding a1, a2) and b; nodes are 20 @ 10, a1 is 40 wide."

	| graph |
	graph := LmGraph new.
	#( #r #a #b #a2 ) do: [ :each | graph addNode: each extent: 20 @ 10 ].
	graph addNode: #a1 extent: 40 @ 10.
	#( #( #r #a ) #( #r #b ) #( #a #a1 ) #( #a #a2 ) ) do: [ :each | graph addEdgeFromModel: each first toModel: each last ].
	graph layout: aLayout.
	^ graph computeLayout
]

{ #category : 'tests' }
LmIndentedTreeLayoutTest >> testBothSidesPutsTheFirstHalfOfTheChildrenOnTheRight [

	| result root |
	result := self resultWith: (LmIndentedTreeLayout new
		           indent: 30;
		           direction: #bothSides;
		           yourself).
	root := result boundsOfModel: #r.
	self assert: (result boundsOfModel: #a) left equals: root center x + 30.
	self assert: (result boundsOfModel: #b) right equals: root center x - 30.
	self assert: (result boundsOfModel: #a1) left equals: root center x + 60
]

{ #category : 'tests' }
LmIndentedTreeLayoutTest >> testBothSidesStartTheirRowsUnderTheRoot [

	| result |
	result := self resultWith: (LmIndentedTreeLayout new
		           direction: #bothSides;
		           yourself).
	self assert: (result boundsOfModel: #a) top equals: (result boundsOfModel: #b) top.
	self assert: (result boundsOfModel: #a) top equals: (result boundsOfModel: #r) bottom + 8
]

{ #category : 'tests' }
LmIndentedTreeLayoutTest >> testChildIsOneIndentRightOfItsParent [

	| result |
	result := self resultWith: (LmIndentedTreeLayout new
		           indent: 30;
		           yourself).
	self assert: (result boundsOfModel: #a) left - (result boundsOfModel: #r) left equals: 30.
	self assert: (result boundsOfModel: #a1) left - (result boundsOfModel: #a) left equals: 30.
	self assert: (result boundsOfModel: #b) left equals: (result boundsOfModel: #a) left
]

{ #category : 'tests' }
LmIndentedTreeLayoutTest >> testEdgesHaveNoElbowsByDefault [

	| result |
	result := self resultWith: LmIndentedTreeLayout new.
	self assert: (self waypointsFrom: #r to: #a in: result) isEmpty
]

{ #category : 'tests' }
LmIndentedTreeLayoutTest >> testElbowGoesDownTheTrunkThenSideways [

	| result root child |
	result := self resultWith: (LmIndentedTreeLayout new
		           indent: 30;
		           elbows: true;
		           yourself).
	root := result boundsOfModel: #r.
	child := result boundsOfModel: #a.
	self assert: (self waypointsFrom: #r to: #a in: result) asArray equals: {
		(root left + 15 @ root bottom).
		(root left + 15 @ child center y) }
]

{ #category : 'tests' }
LmIndentedTreeLayoutTest >> testElbowOfTheLeftSideOfARootLeavesItsMiddle [

	| result root child |
	result := self resultWith: (LmIndentedTreeLayout new
		           indent: 30;
		           direction: #bothSides;
		           elbows: true;
		           yourself).
	root := result boundsOfModel: #r.
	child := result boundsOfModel: #b.
	self assert: (self waypointsFrom: #r to: #b in: result) asArray equals: {
		(root center x - 15 @ root bottom).
		(root center x - 15 @ child center y) }
]

{ #category : 'tests' }
LmIndentedTreeLayoutTest >> testRightLeftIndentsFromTheRightEdge [

	| result |
	result := self resultWith: (LmIndentedTreeLayout new
		           indent: 30;
		           direction: #rightLeft;
		           yourself).
	self assert: (result boundsOfModel: #r) right - (result boundsOfModel: #a) right equals: 30.
	self assert: (result boundsOfModel: #a) right - (result boundsOfModel: #a1) right equals: 30
]

{ #category : 'tests' }
LmIndentedTreeLayoutTest >> testRowsFollowADepthFirstWalk [

	| result tops |
	result := self resultWith: LmIndentedTreeLayout new.
	tops := #( #r #a #a1 #a2 #b ) collect: [ :each | (result boundsOfModel: each) top ].
	self assert: tops equals: tops copy sort.
	self assert: tops asSet size equals: 5
]

{ #category : 'tests' }
LmIndentedTreeLayoutTest >> testRowsKeepTheVerticalGap [

	| result |
	result := self resultWith: (LmIndentedTreeLayout new
		           verticalGap: 5;
		           yourself).
	self assert: (result boundsOfModel: #a) top - (result boundsOfModel: #r) bottom equals: 5
]

{ #category : 'tests' }
LmIndentedTreeLayoutTest >> testSeveralRootsFollowEachOther [

	| graph result |
	graph := LmGraph new.
	#( #r #x #s #y ) do: [ :each | graph addNode: each extent: 20 @ 10 ].
	graph addEdgeFromModel: #r toModel: #x.
	graph addEdgeFromModel: #s toModel: #y.
	graph layout: LmIndentedTreeLayout new.
	result := graph computeLayout.
	self assert: (result boundsOfModel: #s) left equals: (result boundsOfModel: #r) left.
	self assert: (result boundsOfModel: #s) top > (result boundsOfModel: #x) top
]

{ #category : 'private' }
LmIndentedTreeLayoutTest >> waypointsFrom: aSymbol to: anotherSymbol in: aResult [

	^ aResult absoluteWaypointsOf:
		  (aResult graph edges detect: [ :each | each source model = aSymbol and: [ each target model = anotherSymbol ] ])
]
