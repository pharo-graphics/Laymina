"
I am the root of the layouts that combine other layouts: a subclass cuts a level into groups of nodes, places each group with a layout of its choice, and I place the groups with `arrangementLayout`, each group seen as one box enclosing its nodes. See `LmLayout` for what all layouts share.

```
   level  ->  groups (chosen by a subclass)  ->  arrangement
   a b c d e   {a b c}   {d e}                  +-------+ +-----+
               each group placed by its own     | group | | grp |
               layout, then seen as one box     +-------+ +-----+
```

## Examples

```
LmComponentsLayout exampleTreesInFlow.
LmConditionalLayout exampleLeavesInAGrid
```

## Design Rationale

- **Combinators place nothing themselves.** `LmComponentsLayout` (one group per connected component) and `LmConditionalLayout` (nodes satisfying a condition, then the others) differ only in how they cut a level and which layout places each group; arranging the groups and moving them is the same, so it lives here (`arrange:on:`).
- **The arrangement layout sees one node per group: the `LmLevel` of that group**, with the extent of its placement bounds and no edge. Layouts use their nodes as keys only, so a level serves as a node; a layout that would send node messages (`model`) to them does not fit as arrangement layout.
- Edges joining two groups play no part in the placement; the router draws them. Waypoints given by the layout of a group (bends of a layered layout) move with their group.

## Usage

1. A subclass implements `place:`: it builds the level of each group (`LmLevel>>components`, `LmLevel>>restrictedTo:`), places each with its layout and answers `self arrange: placements on: aLevel`.
2. My subclasses describe `arrangementLayout` in their own `parametersOn:`, after the layouts of their groups, with the default that suits them.

## Implementation Notes

`arrange:on:` builds the level of boxes (`boxLevelOf:`), lets `arrangementLayout` place it, then translates each group placement so that its bounds start where its box is, and copies it into the result.

## Invariants and Assumptions

- Groups never overlap when the arrangement layout does not overlap boxes.
- The groups given to `arrange:on:` are disjoint and cover the level.
"
Class {
	#name : 'LmGroupingLayout',
	#superclass : 'LmLayout',
	#instVars : [
		'arrangementLayout'
	],
	#category : 'Laymina-Layouts',
	#package : 'Laymina',
	#tag : 'Layouts'
}

{ #category : 'testing' }
LmGroupingLayout class >> isAbstract [

	^ self == LmGroupingLayout
]

{ #category : 'samples' }
LmGroupingLayout class >> sampleForest [

	<layoutSample>
	^ self newSample
		  name: 'Forest and lone nodes';
		  description:
			  'Three small trees and four nodes without edges: each connected part is laid out alone, then the parts are arranged.';
		  nodes:
			  #( #Router #StraightRouter #PolylineRouter #SplineRouter #Container #Graph #Node #Run #ClusterRun #TreeRun #Point #Rectangle
			     #Color #Font );
		  edges: #( #( #Router #StraightRouter ) #( #Router #PolylineRouter ) #( #PolylineRouter #SplineRouter )
			     #( #Container #Graph ) #( #Container #Node ) #( #Run #ClusterRun ) #( #Run #TreeRun ) );
		  yourself
]

{ #category : 'private' }
LmGroupingLayout >> arrange: aCollectionOfPlacements on: aLevel [
	"Place the boxes of aCollectionOfPlacements, each placing a part of aLevel, with the arrangement layout; answer a placement of aLevel where each part is moved where its box went."

	| arrangement result |
	arrangement := arrangementLayout place: (self boxLevelOf: aCollectionOfPlacements).
	result := LmPlacement on: aLevel.
	aCollectionOfPlacements do: [ :each |
		each translateBy: (arrangement positionOf: each level) - each bounds origin.
		result addAll: each ].
	^ result
]

{ #category : 'accessing' }
LmGroupingLayout >> arrangementLayout [

	^ arrangementLayout
]

{ #category : 'accessing' }
LmGroupingLayout >> arrangementLayout: aLayout [

	arrangementLayout := aLayout
]

{ #category : 'private' }
LmGroupingLayout >> boxLevelOf: aCollectionOfPlacements [
	"Answer a level with one node per placement, the level it places, as large as the placement bounds and without edges."

	| extents |
	extents := IdentityDictionary new.
	aCollectionOfPlacements do: [ :each | extents at: each level put: each bounds extent ].
	^ LmLevel nodes: (aCollectionOfPlacements collect: [ :each | each level ]) extents: extents edges: #(  )
]
